import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import util.DatabaseConnection;

@WebServlet("/parentDashboard")
public class parentDashboard extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {

        request.setAttribute("activeTab", "dashboard");

        HttpSession session = request.getSession(false);

        if (session == null || session.getAttribute("parentID") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        int parentID = 0;
        try {
            parentID = Integer.parseInt(String.valueOf(session.getAttribute("parentID")).trim());
        } catch (NumberFormatException e) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String parentName = (session.getAttribute("parentName") != null)
                ? String.valueOf(session.getAttribute("parentName"))
                : "Parent";
        String parentTitle = "Guardian";

        String selectedStudentIdParam = request.getParameter("studentID");
        if (selectedStudentIdParam == null || selectedStudentIdParam.trim().isEmpty()) {
            selectedStudentIdParam = request.getParameter("studentId");
        }

        int selectedStudentId = 0;
        if (selectedStudentIdParam != null && !selectedStudentIdParam.trim().isEmpty()) {
            try {
                selectedStudentId = Integer.parseInt(selectedStudentIdParam.trim());
            } catch (NumberFormatException ignored) {}
        }

        HashMap<String, Object> currentStudent = new HashMap<>();
        List<HashMap<String, Object>> registeredChildren = new ArrayList<>();
        List<HashMap<String, Object>> parentNewsList = new ArrayList<>();

        int completedMilestones = 0;
        int photoProofsCount = 0;
        int averageLevel = 0;

        try (Connection conn = DatabaseConnection.getConnection()) {
            if (conn != null) {
                // 1. Ambil data Ibu Bapa
                String sqlParent = "SELECT PARENTNAME FROM PARENT WHERE PARENTID = ?";
                try (PreparedStatement psParent = conn.prepareStatement(sqlParent)) {
                    psParent.setInt(1, parentID);
                    try (ResultSet rsParent = psParent.executeQuery()) {
                        if (rsParent.next() && rsParent.getString("PARENTNAME") != null) {
                            parentName = rsParent.getString("PARENTNAME");
                        }
                    }
                }

                // 2. Ambil senarai anak di bawah PARENTID ini
                String sqlChildren = "SELECT s.STUDENTID, s.STUDENTNAME, s.CLASSID, c.CLASSNAME, s.STUDENTAGE, s.STUDENTGENDER " +
                                     "FROM STUDENT s LEFT JOIN CLASS c ON s.CLASSID = c.CLASSID " +
                                     "WHERE s.PARENTID = ? ORDER BY s.STUDENTID ASC";
                try (PreparedStatement psChildren = conn.prepareStatement(sqlChildren)) {
                    psChildren.setInt(1, parentID);
                    try (ResultSet rsChildren = psChildren.executeQuery()) {
                        while (rsChildren.next()) {
                            HashMap<String, Object> child = new HashMap<>();
                            int stId = rsChildren.getInt("STUDENTID");
                            String gender = rsChildren.getString("STUDENTGENDER");
                            String clsName = rsChildren.getString("CLASSNAME");

                            child.put("id", stId);
                            child.put("classId", rsChildren.getInt("CLASSID"));
                            child.put("name", rsChildren.getString("STUDENTNAME"));
                            child.put("className", (clsName != null && !clsName.trim().isEmpty()) ? clsName.trim() : "Kindergarten 3B");
                            child.put("age", rsChildren.getInt("STUDENTAGE"));

                            String avatar = ("Girl".equalsIgnoreCase(gender) || "Female".equalsIgnoreCase(gender)) ? "👧" : "👦";
                            child.put("avatarSeed", avatar);

                            registeredChildren.add(child);
                        }
                    }
                }

                // 3. Tentukan anak aktif
                if (!registeredChildren.isEmpty()) {
                    if (selectedStudentId > 0) {
                        for (HashMap<String, Object> child : registeredChildren) {
                            if ((int) child.get("id") == selectedStudentId) {
                                currentStudent = child;
                                break;
                            }
                        }
                    }
                    if (currentStudent.isEmpty()) {
                        currentStudent = registeredChildren.get(0);
                    }
                    selectedStudentId = (int) currentStudent.get("id");
                }

                // 4. Ambil Metrik dari jadual LEARNINGPROGRESS
                if (selectedStudentId > 0) {
                    String sqlMetrics = "SELECT " +
                            "COUNT(*) AS total_logs, " +
                            "NVL(SUM(" +
                            "  CASE WHEN READINGSTATUS = 'Mastered' THEN 1 ELSE 0 END + " +
                            "  CASE WHEN WRITINGSTATUS = 'Mastered' THEN 1 ELSE 0 END + " +
                            "  CASE WHEN COUNTINGSTATUS = 'Mastered' THEN 1 ELSE 0 END" +
                            "), 0) AS milestones_count, " +
                            "NVL(AVG(" + dao.LearningProgressDAO.PERCENT_SQL + "), 0) AS avg_score " +
                            "FROM LEARNINGPROGRESS WHERE STUDENTID = ?";

                    try (PreparedStatement psMetrics = conn.prepareStatement(sqlMetrics)) {
                        psMetrics.setInt(1, selectedStudentId);
                        try (ResultSet rsMetrics = psMetrics.executeQuery()) {
                            if (rsMetrics.next()) {
                                photoProofsCount = rsMetrics.getInt("total_logs");
                                completedMilestones = rsMetrics.getInt("milestones_count");
                                averageLevel = (int) Math.round(rsMetrics.getDouble("avg_score"));
                            }
                        }
                    }
                }

                // 5. Ambil Buletin & Berita Terkini untuk Ibu Bapa dari Oracle (Jadual NEWS + TEACHER)
                String sqlNews = "SELECT n.NEWSID, n.NEWSTITLE, n.NEWSCONTENT, n.NEWSCATEGORY, " +
                                 "n.TARGETAUDIENCE, n.PINNED, n.NEWSATTACHMENT, " +
                                 "TO_CHAR(n.NEWSDATE, 'YYYY-MM-DD') AS FORMATTED_DATE, " +
                                 "NVL(t.TEACHERNAME, 'Keedflix Educator') AS AUTHOR_NAME " +
                                 "FROM NEWS n " +
                                 "LEFT JOIN TEACHER t ON n.TEACHERID = t.TEACHERID " +
                                 "WHERE UPPER(NVL(n.TARGETAUDIENCE, 'ALL')) IN ('ALL', 'PARENTS') " +
                                 "ORDER BY n.PINNED DESC, n.NEWSDATE DESC, n.NEWSID DESC";

                try (PreparedStatement psNews = conn.prepareStatement(sqlNews);
                     ResultSet rsNews = psNews.executeQuery()) {
                    while (rsNews.next()) {
                        HashMap<String, Object> newsItem = new HashMap<>();
                        String category = rsNews.getString("NEWSCATEGORY");
                        if (category == null || category.trim().isEmpty()) {
                            category = "Academic Focus";
                        }

                        String pinRaw = rsNews.getString("PINNED");
                        boolean isPinned = "1".equals(pinRaw) || "Y".equalsIgnoreCase(pinRaw) || "TRUE".equalsIgnoreCase(pinRaw);

                        String rawAtt = rsNews.getString("NEWSATTACHMENT");
                        int attCount = (rawAtt != null && !rawAtt.trim().isEmpty())
                                ? rawAtt.trim().split(",").length
                                : 0;

                        newsItem.put("id", rsNews.getInt("NEWSID"));
                        newsItem.put("title", rsNews.getString("NEWSTITLE"));
                        newsItem.put("content", rsNews.getString("NEWSCONTENT"));
                        newsItem.put("category", category.trim());
                        newsItem.put("pinned", isPinned);
                        newsItem.put("attCount", attCount);
                        newsItem.put("author", rsNews.getString("AUTHOR_NAME"));
                        newsItem.put("date", rsNews.getString("FORMATTED_DATE") != null ? rsNews.getString("FORMATTED_DATE") : "-");

                        parentNewsList.add(newsItem);
                    }
                }
            }
        } catch (SQLException | ClassNotFoundException e) {
            e.printStackTrace();
        }

        // 6. Hantar data ke JSP
        request.setAttribute("parentName", parentName);
        request.setAttribute("parentTitle", parentTitle);
        request.setAttribute("currentStudent", currentStudent);
        request.setAttribute("registeredChildren", registeredChildren);
        request.setAttribute("hasMultipleChildren", registeredChildren.size() > 1);

        request.setAttribute("averageLevel", averageLevel);
        request.setAttribute("photoProofsCount", photoProofsCount);
        request.setAttribute("completedMilestones", completedMilestones);
        request.setAttribute("academicCycle", "Nov 2026");
        request.setAttribute("parentNewsList", parentNewsList);

        request.getRequestDispatcher("parentDashboard.jsp").forward(request, response);
    }
}