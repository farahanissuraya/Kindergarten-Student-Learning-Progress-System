import bean.LearningProgress;
import bean.Student;
import dao.LearningProgressDAO;
import util.DatabaseConnection;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Collections;
import java.util.List;

@WebServlet("/reportDetail")
public class ReportDetailServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private final LearningProgressDAO dao = new LearningProgressDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setAttribute("activeTab", "progress");

        HttpSession session = request.getSession(false);
        String role = (session != null && session.getAttribute("role") != null)
                ? session.getAttribute("role").toString()
                : (session != null && session.getAttribute("userRole") != null)
                ? session.getAttribute("userRole").toString()
                : "Teacher";

        boolean isParent = "Parent".equalsIgnoreCase(role.trim());
        boolean isAdmin  = "Admin".equalsIgnoreCase(role.trim());

        int studentID = 301;
        String sidParam = request.getParameter("studentId");
        if (sidParam == null || sidParam.isEmpty()) sidParam = request.getParameter("studentID");
        if (sidParam != null && !sidParam.isEmpty()) {
            try { studentID = Integer.parseInt(sidParam.trim()); } catch (Exception ignored) {}
        }

        Student student = null;
        try {
            student = dao.getStudentById(studentID);
        } catch (Exception e) {
            e.printStackTrace();
        }

        if (student == null) {
            response.sendRedirect(request.getContextPath() + "/learningProgress");
            return;
        }

        String studentClassName = fetchClassNameById(student.getClassID());
        if (studentClassName == null || studentClassName.trim().isEmpty()) {
            studentClassName = "Kindergarten 3B";
        }

        String latestDate = dao.getLatestReportDate(studentID);
        String reportDate = request.getParameter("reportDate");
        if (reportDate == null || reportDate.trim().isEmpty()) {
            reportDate = latestDate;
        }

        List<LearningProgress> records = (reportDate != null)
                ? dao.getRecordsByStudentAndDate(studentID, reportDate)
                : Collections.emptyList();

        double totalPct = 0;
        String assessorName = "Ms. Clara Davis";

        if (records != null && !records.isEmpty()) {
            for (LearningProgress r : records) {
                totalPct += r.getProgressPercentage();
            }
            int tid = records.get(0).getTeacherID();
            if (tid > 0) {
                String tName = fetchTeacherNameById(tid);
                if (tName != null && !tName.trim().isEmpty()) {
                    assessorName = tName.trim();
                }
            }
        }

        int avgPercentage = (records == null || records.isEmpty())
                ? 0
                : (int) Math.round(totalPct / records.size());
        boolean isLatest = isSameDate(latestDate, reportDate);

        request.setAttribute("student", student);
        request.setAttribute("studentClassName", studentClassName);
        request.setAttribute("assessorName", assessorName);
        request.setAttribute("reportDate", reportDate);
        request.setAttribute("records", records);
        request.setAttribute("avgPercentage", avgPercentage);
        request.setAttribute("isLatest", isLatest);
        request.setAttribute("isParent", isParent);
        request.setAttribute("isAdmin", isAdmin);

        request.getRequestDispatcher("/reportDetail.jsp").forward(request, response);
    }

    private boolean isSameDate(String d1, String d2) {
        if (d1 == null || d2 == null) return false;
        String s1 = d1.trim();
        String s2 = d2.trim();
        if (s1.length() > 10) s1 = s1.substring(0, 10);
        if (s2.length() > 10) s2 = s2.substring(0, 10);
        if (s1.equals(s2)) return true;

        LocalDate ld1 = parseFlexibleDate(s1);
        LocalDate ld2 = parseFlexibleDate(s2);
        return (ld1 != null && ld2 != null && ld1.equals(ld2));
    }

    private LocalDate parseFlexibleDate(String dateStr) {
        DateTimeFormatter[] fmts = new DateTimeFormatter[] {
            DateTimeFormatter.ofPattern("yyyy-MM-dd"),
            DateTimeFormatter.ofPattern("dd-MM-yyyy"),
            DateTimeFormatter.ofPattern("dd/MM/yyyy"),
            DateTimeFormatter.ofPattern("yyyy/MM/dd")
        };
        for (DateTimeFormatter f : fmts) {
            try {
                return LocalDate.parse(dateStr, f);
            } catch (Exception ignored) {}
        }
        return null;
    }

    private String fetchClassNameById(int classId) {
        if (classId <= 0) return null;
        String sql = "SELECT className FROM CLASS WHERE classID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, classId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getString("className");
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    private String fetchTeacherNameById(int teacherId) {
        if (teacherId <= 0) return null;
        String sql = "SELECT teacherName FROM TEACHER WHERE teacherID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, teacherId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getString("teacherName");
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }
}