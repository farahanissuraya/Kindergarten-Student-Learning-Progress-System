import bean.LearningProgress;
import bean.Parent;
import bean.Student;
import dao.LearningProgressDAO;
import util.DatabaseConnection;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

@WebServlet(urlPatterns = {"/learningProgress", "/ProgressServlet"})
public class ProgressServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        request.setAttribute("activeTab", "progress");
        
        HttpSession session = request.getSession(false);
        String userRole = "Teacher";
        Integer loggedParentId = null;
        String loggedParentEmail = null;

        if (session != null) {
            Object roleObj = session.getAttribute("role") != null 
                           ? session.getAttribute("role") 
                           : session.getAttribute("userRole");
            if (roleObj != null && !roleObj.toString().trim().isEmpty()) {
                userRole = roleObj.toString().trim();
            }

            Object userObj = session.getAttribute("user");
            if (userObj instanceof Parent) {
                loggedParentId = ((Parent) userObj).getParentID();
                loggedParentEmail = ((Parent) userObj).getParentEmail();
            }
            if (loggedParentId == null) {
                loggedParentId = parseIntNullable(session.getAttribute("parentID"));
            }
            if (loggedParentId == null) {
                loggedParentId = parseIntNullable(session.getAttribute("parentId"));
            }
            if (loggedParentId == null) {
                loggedParentId = parseIntNullable(session.getAttribute("userID"));
            }
            if (loggedParentId == null) {
                loggedParentId = parseIntNullable(session.getAttribute("userId"));
            }
            if (loggedParentEmail == null && session.getAttribute("userEmail") != null) {
                loggedParentEmail = session.getAttribute("userEmail").toString();
            }
        }

        int studentId = -1;
        String reqStudentId = request.getParameter("studentId");
        if (reqStudentId == null || reqStudentId.trim().isEmpty()) {
            reqStudentId = request.getParameter("studentID");
        }
        Integer parsedReqStudentId = parseIntNullable(reqStudentId);
        if (parsedReqStudentId != null) {
            studentId = parsedReqStudentId;
        }

        Student currentStudent = new Student();
        List<Student> classStudents = new ArrayList<>();
        
        try (Connection conn = DatabaseConnection.getConnection()) {
            if (conn != null) {
                if ("Parent".equalsIgnoreCase(userRole) && loggedParentId == null && loggedParentEmail != null) {
                    String sqlFindParent = "SELECT parentID FROM PARENT WHERE LOWER(parentEmail) = LOWER(?)";
                    try (PreparedStatement ps = conn.prepareStatement(sqlFindParent)) {
                        ps.setString(1, loggedParentEmail);
                        try (ResultSet rs = ps.executeQuery()) {
                            if (rs.next()) {
                                loggedParentId = rs.getInt("parentID");
                            }
                        }
                    }
                }

                String sqlStudents = ("Parent".equalsIgnoreCase(userRole) && loggedParentId != null)
                        ? "SELECT s.studentID, s.studentName, s.studentAge, s.parentID, s.classID, c.className " +
                          "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                          "WHERE s.parentID = ? ORDER BY s.studentID ASC"
                        : "SELECT s.studentID, s.studentName, s.studentAge, s.parentID, s.classID, c.className " +
                          "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                          "ORDER BY s.studentID ASC";

                try (PreparedStatement ps = conn.prepareStatement(sqlStudents)) {
                    if ("Parent".equalsIgnoreCase(userRole) && loggedParentId != null) {
                        ps.setInt(1, loggedParentId);
                    }
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            Student st = new Student();
                            st.setStudentID(rs.getInt("studentID"));
                            st.setStudentName(rs.getString("studentName"));
                            st.setStudentAge(rs.getInt("studentAge"));
                            st.setParentID(rs.getInt("parentID"));
                            st.setClassID(rs.getInt("classID"));
                            classStudents.add(st);
                        }
                    }
                }

                if (!classStudents.isEmpty()) {
                    if (studentId != -1) {
                        for (Student st : classStudents) {
                            if (st.getStudentID() == studentId) {
                                currentStudent = st;
                                break;
                            }
                        }
                    }
                    if (currentStudent.getStudentName() == null) {
                        currentStudent = classStudents.get(0);
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        if (currentStudent.getStudentName() == null) {
            currentStudent.setStudentID(301);
            currentStudent.setStudentName("Leo Vance");
            currentStudent.setStudentAge(5);
            currentStudent.setClassID(1);
            classStudents.add(currentStudent);
        }

        LearningProgressDAO dao = new LearningProgressDAO();
        List<LearningProgress> progressList = new ArrayList<>();
        try {
            progressList = dao.getProgressByStudentId(currentStudent.getStudentID());
        } catch (Exception e) {
            e.printStackTrace();
        }

        request.setAttribute("userRole", userRole);
        request.setAttribute("student", currentStudent);
        request.setAttribute("classStudents", classStudents);
        request.setAttribute("progressList", progressList);

        request.getRequestDispatcher("learningProgress.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        request.setCharacterEncoding("UTF-8");
        String action = request.getParameter("action");
        LearningProgressDAO dao = new LearningProgressDAO();

        HttpSession session = request.getSession(false);
        int teacherId = 102;
        if (session != null) {
            Integer sidTeacher = parseIntNullable(
                    session.getAttribute("teacherID") != null
                            ? session.getAttribute("teacherID")
                            : session.getAttribute("teacherId"));
            if (sidTeacher != null && sidTeacher > 0) {
                teacherId = sidTeacher;
            }
        }

        try {
            if ("create".equals(action) || "update".equals(action)) {
                LearningProgress lp = new LearningProgress();
                Integer parsedStudentId = parseIntNullable(request.getParameter("studentID"));
                int studentId = (parsedStudentId != null) ? parsedStudentId : 301;
                lp.setStudentID(studentId);
                lp.setTeacherID(teacherId);
                lp.setProgressDate(formatToOracleDate(request.getParameter("progressDate")));

                String readingTopic = request.getParameter("readingTopic");
                int readingRating = parseScale(request.getParameter("readingRating"));
                String readingComment = request.getParameter("readingComment");

                String writingTopic = request.getParameter("writingTopic");
                int writingRating = parseScale(request.getParameter("writingRating"));
                String writingComment = request.getParameter("writingComment");

                String countingTopic = request.getParameter("countingTopic");
                int countingRating = parseScale(request.getParameter("countingRating"));
                String countingComment = request.getParameter("countingComment");

                double avgScale = (readingRating + writingRating + countingRating) / 3.0;
                double overallPct = Math.round((avgScale * 20.0) * 10.0) / 10.0;

                lp.setReadingTopic((readingTopic != null && !readingTopic.trim().isEmpty()) ? readingTopic.trim() : "Pentaksiran Reading");
                lp.setReadingRating(readingRating);
                lp.setReadingStatus(getStatusFromScale(readingRating));
                lp.setReadingComment(readingComment);

                lp.setWritingTopic((writingTopic != null && !writingTopic.trim().isEmpty()) ? writingTopic.trim() : "Pentaksiran Writing");
                lp.setWritingRating(writingRating);
                lp.setWritingStatus(getStatusFromScale(writingRating));
                lp.setWritingComment(writingComment);

                lp.setCountingTopic((countingTopic != null && !countingTopic.trim().isEmpty()) ? countingTopic.trim() : "Pentaksiran Counting");
                lp.setCountingRating(countingRating);
                lp.setCountingStatus(getStatusFromScale(countingRating));
                lp.setCountingComment(countingComment);

                lp.setProgressPercentage(overallPct);
                lp.setHomeRecommendation(request.getParameter("homeRecommendation"));

                if ("create".equals(action)) {
                    dao.addProgress(lp);
                } else {
                    Integer pid = parseIntNullable(request.getParameter("progressID"));
                    if (pid != null) {
                        lp.setProgressID(pid);
                    }
                    dao.updateProgress(lp);
                }
                response.sendRedirect(request.getContextPath() + "/learningProgress?studentId=" + studentId);
                return;

            } else if ("delete".equals(action)) {
                Integer parsedStudentId = parseIntNullable(request.getParameter("studentID"));
                int studentId = (parsedStudentId != null) ? parsedStudentId : 301;
                String reportDate = request.getParameter("reportDate");
                String progressIdStr = request.getParameter("progressID");

                int deletedRows = 0;

                if (reportDate != null && !reportDate.trim().isEmpty()) {
                    String cleanDate = reportDate.trim();
                    if (cleanDate.length() >= 10) {
                        cleanDate = cleanDate.substring(0, 10);
                    }
                    String datePattern = (cleanDate.length() == 10 && cleanDate.charAt(4) == '-')
                                       ? "YYYY-MM-DD" : "DD-MM-YYYY";

                    try (Connection conn = DatabaseConnection.getConnection()) {
                        if (conn != null) {
                            String sql = "DELETE FROM LEARNINGPROGRESS " +
                                         "WHERE studentID = ? " +
                                         "AND (TO_CHAR(progressDate, '" + datePattern + "') = ? " +
                                         "OR TRUNC(progressDate) = TO_DATE(?, '" + datePattern + "'))";
                            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                                ps.setInt(1, studentId);
                                ps.setString(2, cleanDate);
                                ps.setString(3, cleanDate);
                                deletedRows = ps.executeUpdate();
                            }
                        }
                    }
                }

                if (deletedRows == 0 && progressIdStr != null && !progressIdStr.trim().isEmpty()) {
                    Integer progressId = parseIntNullable(progressIdStr);
                    if (progressId != null) {
                        dao.deleteProgress(progressId);
                    }
                }

                response.sendRedirect(request.getContextPath() + "/ProgressServlet?studentId=" + studentId);
                return;
            }
            
        } catch (Exception e) {
            e.printStackTrace();
        }
        doGet(request, response);
    }

    private Integer parseIntNullable(Object raw) {
        if (raw == null) return null;
        String s = raw.toString().trim();
        if (s.isEmpty()) return null;
        try {
            return Integer.parseInt(s);
        } catch (NumberFormatException e) {
            String digits = s.replaceAll("\\D+", "");
            if (digits.isEmpty()) return null;
            try {
                return Integer.parseInt(digits);
            } catch (NumberFormatException ignored) {
                return null;
            }
        }
    }

    private int parseScale(String val) {
        if (val == null || val.trim().isEmpty()) return 4;
        try {
            int s = Integer.parseInt(val.trim());
            return (s >= 1 && s <= 5) ? s : 4;
        } catch (NumberFormatException e) {
            return 4;
        }
    }

    private String formatToOracleDate(String dateStr) {
        if (dateStr == null || dateStr.trim().isEmpty()) {
            return new java.text.SimpleDateFormat("dd-MM-yyyy").format(new java.util.Date());
        }
        String d = dateStr.trim();
        if (d.matches("\\d{4}-\\d{2}-\\d{2}")) {
            String[] parts = d.split("-");
            return parts[2] + "-" + parts[1] + "-" + parts[0];
        }
        return d;
    }

    private String getStatusFromScale(int scale) {
        switch (scale) {
            case 5: return "Mastered";
            case 4: return "Proficient";
            case 3: return "Developing";
            case 2: return "Emerging";
            default: return "Not Started";
        }
    }
}