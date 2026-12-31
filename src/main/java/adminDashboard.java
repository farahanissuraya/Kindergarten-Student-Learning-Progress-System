import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;

import bean.Teacher;
import dao.AdminDAO;
import dao.NewsDAO;
import dao.ParentDAO;
import dao.StudentDAO;
import dao.TeacherDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import util.DatabaseConnection;
import util.Lang;

@WebServlet("/adminDashboard")
public class adminDashboard extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private AdminDAO adminDAO;
    private TeacherDAO teacherDAO;
    private ParentDAO parentDAO;
    private StudentDAO studentDAO;
    private NewsDAO newsDAO;

    @Override
    public void init() throws ServletException {
        adminDAO = new AdminDAO();
        teacherDAO = new TeacherDAO();
        parentDAO = new ParentDAO();
        studentDAO = new StudentDAO();
        newsDAO = new NewsDAO();
    }

    private String getInitials(String name) {
        if (name == null || name.trim().isEmpty()) {
            return "--";
        }
        String[] parts = name.trim().split("\\s+");
        if (parts.length == 1) {
            return parts[0].substring(0, Math.min(2, parts[0].length())).toUpperCase();
        }
        return ("" + parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase();
    }

    private String shortClassLabel(String className) {
        if (className == null) {
            return "";
        }
        return className.replaceAll("(?i)Kindergarten\\s*", "").trim();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setAttribute("activeTab", "dashboard");

        HttpSession session = request.getSession(false);
        Teacher loggedInTeacher = (session != null) ? (Teacher) session.getAttribute("user") : null;
        String role = (session != null) ? (String) session.getAttribute("role") : null;

        if (loggedInTeacher == null && role == null) {
            response.sendRedirect("login.jsp");
            return;
        }

        int totalAdmins = 0;
        int totalTeachers = 0;
        int totalParents = 0;
        int totalStudents = 0;
        int totalNews = 0;
        int assignedTeachers = 0;

        int classesCompleted = 0;
        int classesInDraft = 0;
        int classesNotStarted = 0;

        List<HashMap<String, Object>> classList = new ArrayList<>();
        List<HashMap<String, Object>> radarSeries = new ArrayList<>();
        List<String[]> activityFeed = new ArrayList<>();

        LocalDate today = LocalDate.now();

        try {
            totalAdmins = adminDAO.getAllAdmins().size();
            totalTeachers = teacherDAO.getTeacherCount();
            totalParents = parentDAO.getParentCount();
            totalStudents = studentDAO.getStudentCount();
            totalNews = newsDAO.getNewsCount();
        } catch (Exception e) {
            e.printStackTrace();
        }

        try (Connection conn = DatabaseConnection.getConnection()) {
            if (conn != null) {
                // 1. Kira bilangan guru yang telah ditugaskan ke kelas
                String sqlAssigned = "SELECT COUNT(DISTINCT teacherID) AS cnt FROM CLASS WHERE teacherID IS NOT NULL";
                try (PreparedStatement ps = conn.prepareStatement(sqlAssigned);
                     ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        assignedTeachers = rs.getInt("cnt");
                    }
                }

                // 2. Dapatkan senarai kelas, bilangan murid, guru bertugas & status laporan bulan semasa
                String sqlClasses =
                    "SELECT c.classID, c.className, t.teacherName, " +
                    "       (SELECT COUNT(*) FROM STUDENT s WHERE s.classID = c.classID) AS studentCnt, " +
                    "       (SELECT COUNT(DISTINCT lp.studentID) FROM LEARNINGPROGRESS lp " +
                    "        JOIN STUDENT s2 ON lp.studentID = s2.studentID " +
                    "        WHERE s2.classID = c.classID " +
                    "          AND EXTRACT(MONTH FROM lp.progressDate) = ? " +
                    "          AND EXTRACT(YEAR FROM lp.progressDate) = ?) AS assessedMonthCnt " +
                    "FROM CLASS c " +
                    "LEFT JOIN TEACHER t ON c.teacherID = t.teacherID " +
                    "ORDER BY c.classID ASC";

                try (PreparedStatement ps = conn.prepareStatement(sqlClasses)) {
                    ps.setInt(1, today.getMonthValue());
                    ps.setInt(2, today.getYear());
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            int cid = rs.getInt("classID");
                            String cname = rs.getString("className");
                            String tname = rs.getString("teacherName");
                            int scnt = rs.getInt("studentCnt");
                            int assessedCnt = rs.getInt("assessedMonthCnt");

                            String ageLabel = Lang.t(request, "5 years old", "5 tahun");
                            if (cname != null && cname.contains("4")) {
                                ageLabel = Lang.t(request, "4 years old", "4 tahun");
                            } else if (cname != null && cname.contains("6")) {
                                ageLabel = Lang.t(request, "6 years old", "6 tahun");
                            }

                            HashMap<String, Object> row = new HashMap<>();
                            row.put("classID", cid);
                            row.put("className", (cname != null && !cname.trim().isEmpty()) ? cname.trim() : Lang.t(request, "Class ", "Kelas ") + cid);
                            row.put("ageLabel", ageLabel);
                            row.put("studentCount", scnt);
                            row.put("teacherName", (tname != null && !tname.trim().isEmpty()) ? tname.trim() : Lang.t(request, "Not Assigned", "Belum Ditugaskan"));
                            row.put("initials", getInitials(tname));
                            classList.add(row);

                            if (scnt > 0 && assessedCnt >= scnt) {
                                classesCompleted++;
                            } else if (assessedCnt > 0) {
                                classesInDraft++;
                            } else {
                                classesNotStarted++;
                            }
                        }
                    }
                }

                // 3. Dapatkan purata penguasaan 3 teras (Membaca, Menulis, Mengira) mengikut kelas
                String sqlRadar =
                    // Purata setiap murid dahulu, kemudian purata kelas (setiap murid dikira sama berat)
                    "SELECT c.classID, c.className, " +
                    "       ROUND(AVG(m.avgR), 1) AS avgRead, " +
                    "       ROUND(AVG(m.avgW), 1) AS avgWrite, " +
                    "       ROUND(AVG(m.avgC), 1) AS avgCount " +
                    "FROM CLASS c JOIN (" +
                    "  SELECT s.classID, s.studentID, " +
                    "         AVG(NULLIF(lp.readingRating, 0)) AS avgR, " +
                    "         AVG(NULLIF(lp.writingRating, 0)) AS avgW, " +
                    "         AVG(NULLIF(lp.countingRating, 0)) AS avgC " +
                    "  FROM STUDENT s JOIN LEARNINGPROGRESS lp ON lp.studentID = s.studentID " +
                    "  GROUP BY s.classID, s.studentID" +
                    ") m ON m.classID = c.classID " +
                    "GROUP BY c.classID, c.className " +
                    "ORDER BY c.classID ASC";

                String[] paletteColors = {"#D97706", "#6D28D9", "#0D9488"};
                String[] paletteFills  = {"rgba(251, 191, 36, 0.22)", "rgba(124, 58, 237, 0.20)", "rgba(20, 184, 166, 0.22)"};
                String[] shapeTypes    = {"triangle", "circle", "square"};

                try (PreparedStatement ps = conn.prepareStatement(sqlRadar);
                     ResultSet rs = ps.executeQuery()) {
                    int idx = 0;
                    while (rs.next() && idx < 3) {
                        double rVal = rs.getDouble("avgRead");
                        double wVal = rs.getDouble("avgWrite");
                        double cVal = rs.getDouble("avgCount");
                        if (rVal > 0 || wVal > 0 || cVal > 0) {
                            String cname = rs.getString("className");
                            HashMap<String, Object> sr = new HashMap<>();
                            sr.put("shortName", shortClassLabel(cname));
                            sr.put("fullName", cname);
                            sr.put("read", rVal);
                            sr.put("write", wVal);
                            sr.put("count", cVal);
                            sr.put("stroke", paletteColors[idx % 3]);
                            sr.put("fill", paletteFills[idx % 3]);
                            sr.put("shape", shapeTypes[idx % 3]);
                            radarSeries.add(sr);
                            idx++;
                        }
                    }
                }

                // 4. Dapatkan suapan aktiviti terkini daripada LEARNINGPROGRESS & NEWS
                String sqlActivity =
                    "SELECT dtLabel, msgText FROM (" +
                    "  SELECT TO_CHAR(lp.progressDate, 'DD-MM') AS dtLabel, " +
                    "         NVL(t.teacherName, '" + Lang.t(request, "Class teacher", "Guru Kelas") + "') || '" + Lang.t(request, " saved an assessment for ", " menyimpan penilaian ") + "' || NVL(c.className, '" + Lang.t(request, "a class", "kelas") + "') || '.' AS msgText, " +
                    "         lp.progressDate AS sortDt " +
                    "  FROM LEARNINGPROGRESS lp " +
                    "  JOIN STUDENT s ON lp.studentID = s.studentID " +
                    "  LEFT JOIN CLASS c ON s.classID = c.classID " +
                    "  LEFT JOIN TEACHER t ON c.teacherID = t.teacherID " +
                    "  UNION ALL " +
                    "  SELECT TO_CHAR(n.newsDate, 'DD-MM') AS dtLabel, " +
                    "         '" + Lang.t(request, "New announcement posted: ", "Pengumuman baharu disiarkan: ") + "' || n.newsTitle || '.' AS msgText, " +
                    "         n.newsDate AS sortDt " +
                    "  FROM NEWS n " +
                    "  ORDER BY sortDt DESC" +
                    ") WHERE ROWNUM <= 4";

                try (PreparedStatement ps = conn.prepareStatement(sqlActivity);
                     ResultSet rs = ps.executeQuery()) {
                    String[] shortMonths = Lang.monthsShort(request);
                    while (rs.next()) {
                        String[] dm = rs.getString("dtLabel").split("-");   // "24-12" -> "24 Dis"
                        activityFeed.add(new String[]{
                            dm[0] + " " + shortMonths[Integer.parseInt(dm[1]) - 1],
                            rs.getString("msgText")
                        });
                    }
                } catch (Exception ignored) {}
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        int totalAccounts = totalTeachers + totalParents;

        request.setAttribute("totalAdmins", totalAdmins);
        request.setAttribute("totalAccounts", totalAccounts);
        request.setAttribute("totalTeachers", totalTeachers);
        request.setAttribute("assignedTeachers", assignedTeachers);
        request.setAttribute("totalParents", totalParents);
        request.setAttribute("totalStudents", totalStudents);
        request.setAttribute("totalNews", totalNews);

        request.setAttribute("classList", classList);
        request.setAttribute("classesCompleted", classesCompleted);
        request.setAttribute("classesInDraft", classesInDraft);
        request.setAttribute("classesNotStarted", classesNotStarted);
        request.setAttribute("radarSeries", radarSeries);
        request.setAttribute("activityFeed", activityFeed);

        request.getRequestDispatcher("adminDashboard.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String action = request.getParameter("action");
        if ("certifyCycle".equals(action)) {
            HttpSession session = request.getSession(false);
            if (session != null) {
                session.setAttribute("lastCertifiedLabel", request.getParameter("cycleLabel"));
            }
        }
        doGet(request, response);
    }
}