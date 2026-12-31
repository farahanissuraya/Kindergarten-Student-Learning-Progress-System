import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import util.DatabaseConnection;
import util.Lang;

@WebServlet("/teacherDashboard")
public class teacherDashboard extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setAttribute("activeTab", "dashboard");

        HttpSession session = request.getSession(false);
        int teacherId = 102;
        if (session != null) {
            Object rawTid = session.getAttribute("teacherID") != null
                    ? session.getAttribute("teacherID")
                    : (session.getAttribute("teacherId") != null
                    ? session.getAttribute("teacherId")
                    : session.getAttribute("userId"));
            if (rawTid != null) {
                try {
                    teacherId = Integer.parseInt(rawTid.toString().replaceAll("\\D+", ""));
                } catch (Exception ignored) {}
            }
        }

        String selectedStudentId = request.getParameter("studentId");

        String teacherName = "Eleanor Ward";
        String teacherTitle = Lang.t(request, "Class Teacher", "Guru Kelas");
        String className = Lang.t(request, "No class assigned", "Belum ada kelas");
        int classId = 0;

        List<Map<String, Object>> students = new ArrayList<>();
        Map<String, Object> currentStudent = new HashMap<>();

        int totalObservations = 0;
        int totalMilestones = 0;

        try (Connection conn = DatabaseConnection.getConnection()) {
            if (conn != null) {
                // 1. Dapatkan maklumat guru
                String sqlTeacher = "SELECT teacherName FROM TEACHER WHERE teacherID = ?";
                try (PreparedStatement ps = conn.prepareStatement(sqlTeacher)) {
                    ps.setInt(1, teacherId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            String tName = rs.getString("teacherName");
                            if (tName != null && !tName.trim().isEmpty()) {
                                teacherName = tName.trim();
                            }
                        }
                    }
                }

                // Kelas guru disimpan dalam jadual CLASS, bukan TEACHER
                String sqlClass = "SELECT classID, className FROM CLASS WHERE teacherID = ? ORDER BY classID";
                try (PreparedStatement ps = conn.prepareStatement(sqlClass)) {
                    ps.setInt(1, teacherId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            classId = rs.getInt("classID");
                            if (rs.getString("className") != null) {
                                className = rs.getString("className").trim();
                            }
                        }
                    }
                }

                // 2. Dapatkan senarai murid dalam kelas
                String sqlStudents = "SELECT s.studentID, s.studentName, s.studentAge, s.classID, c.className " +
                                     "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                                     "WHERE (? <= 0 OR s.classID = ?) " +
                                     "ORDER BY s.studentID ASC";
                try (PreparedStatement ps = conn.prepareStatement(sqlStudents)) {
                    ps.setInt(1, classId);
                    ps.setInt(2, classId);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            Map<String, Object> student = new HashMap<>();
                            student.put("id", rs.getInt("studentID"));
                            student.put("name", rs.getString("studentName"));
                            student.put("age", rs.getInt("studentAge"));
                            String sCls = rs.getString("className");
                            student.put("className", (sCls != null && !sCls.trim().isEmpty()) ? sCls.trim() : className);
                            student.put("avatarSeed", "🧒");
                            students.add(student);
                        }
                    }
                }

                // Jika tiada murid di bawah classId khusus, ambil semua murid
                if (students.isEmpty() && classId > 0) {
                    String sqlAllStudents = "SELECT s.studentID, s.studentName, s.studentAge, c.className " +
                                            "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                                            "ORDER BY s.studentID ASC";
                    try (PreparedStatement ps = conn.prepareStatement(sqlAllStudents);
                         ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            Map<String, Object> student = new HashMap<>();
                            student.put("id", rs.getInt("studentID"));
                            student.put("name", rs.getString("studentName"));
                            student.put("age", rs.getInt("studentAge"));
                            String sCls = rs.getString("className");
                            student.put("className", (sCls != null && !sCls.trim().isEmpty()) ? sCls.trim() : className);
                            student.put("avatarSeed", "🧒");
                            students.add(student);
                        }
                    }
                }

                // 3. Tetapkan murid aktif / terpilih
                if (!students.isEmpty()) {
                    if (selectedStudentId != null && !selectedStudentId.trim().isEmpty()) {
                        for (Map<String, Object> s : students) {
                            if (String.valueOf(s.get("id")).equals(selectedStudentId.trim())) {
                                currentStudent = s;
                                break;
                            }
                        }
                    }
                    if (currentStudent.isEmpty()) {
                        currentStudent = students.get(0);
                    }
                }

                // 4. Kira jumlah rekod pemerhatian dan pencapaian daripada LEARNINGPROGRESS
                String sqlMetrics = "SELECT COUNT(*) AS total_obs, " +
                                    "SUM(CASE WHEN " + dao.LearningProgressDAO.PERCENT_SQL + " >= 80 THEN 1 ELSE 0 END) AS total_miles " +
                                    "FROM LEARNINGPROGRESS lp " +
                                    "JOIN STUDENT s ON lp.studentID = s.studentID " +
                                    "WHERE (? <= 0 OR s.classID = ?)";
                try (PreparedStatement ps = conn.prepareStatement(sqlMetrics)) {
                    ps.setInt(1, classId);
                    ps.setInt(2, classId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            totalObservations = rs.getInt("total_obs");
                            totalMilestones = rs.getInt("total_miles");
                        }
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        if (currentStudent.isEmpty()) {
            currentStudent.put("id", 301);
            currentStudent.put("name", "Leo Vance");
            currentStudent.put("className", className);
            currentStudent.put("age", 5);
            currentStudent.put("avatarSeed", "🦁");
            if (students.isEmpty()) {
                students.add(currentStudent);
            }
        }

        request.setAttribute("teacherName", teacherName);
        request.setAttribute("teacherTitle", teacherTitle);
        request.setAttribute("className", className);
        request.setAttribute("students", students);
        request.setAttribute("currentStudent", currentStudent);
        request.setAttribute("totalObservations", totalObservations);
        request.setAttribute("totalMilestones", totalMilestones);

        request.getRequestDispatcher("teacherDashboard.jsp").forward(request, response);
    }
}