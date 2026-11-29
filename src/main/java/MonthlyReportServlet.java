import bean.LearningProgress;
import bean.Student;
import dao.LearningProgressDAO;
import util.DatabaseConnection;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.io.PrintWriter;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.text.SimpleDateFormat;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.*;

@WebServlet("/MonthlyReportServlet")
public class MonthlyReportServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private final LearningProgressDAO dao = new LearningProgressDAO();

    private static final DateTimeFormatter[] DATE_PARSERS = new DateTimeFormatter[] {
        DateTimeFormatter.ofPattern("dd-MM-yyyy"),
        DateTimeFormatter.ofPattern("yyyy-MM-dd"),
        DateTimeFormatter.ofPattern("dd/MM/yyyy"),
        DateTimeFormatter.ofPattern("yyyy/MM/dd")
    };

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        response.setContentType("application/json; charset=UTF-8");
        PrintWriter out = response.getWriter();

        int studentID = -1;
        String sidParam = request.getParameter("studentId");
        if (sidParam == null || sidParam.isEmpty()) sidParam = request.getParameter("studentID");
        if (sidParam != null && !sidParam.isEmpty()) {
            try { studentID = Integer.parseInt(sidParam.trim()); } catch (Exception ignored) {}
        }

        Student student = fetchStudentById(studentID);
        if (student == null) {
            out.print("{\"error\":\"Murid tidak ditemui\"}");
            return;
        }

        String studentClassName = fetchClassNameById(student.getClassID());
        if (studentClassName == null || studentClassName.trim().isEmpty()) {
            studentClassName = "Kindergarten 3B";
        }

        // Ambil semua rekod pentaksiran murid dari LEARNINGPROGRESS
        List<LearningProgress> allRecords = new ArrayList<>();
        try {
            allRecords = dao.getProgressByStudentId(studentID);
        } catch (Exception e) {
            e.printStackTrace();
        }

        // Kumpul senarai bulan unik (YYYY-MM) mengikut urutan tarikh terbaharu
        Set<String> availableMonths = new LinkedHashSet<>();
        Map<LocalDate, LearningProgress> datedRecords = new TreeMap<>(Comparator.reverseOrder());

        for (LearningProgress lp : allRecords) {
            LocalDate parsed = parseDateSafe(lp.getProgressDate());
            if (parsed != null) {
                String ym = String.format("%04d-%02d", parsed.getYear(), parsed.getMonthValue());
                availableMonths.add(ym);
                datedRecords.put(parsed, lp);
            }
        }

        String selectedMonth = request.getParameter("month");
        if (selectedMonth == null || selectedMonth.trim().isEmpty() || !availableMonths.contains(selectedMonth.trim())) {
            if (!availableMonths.isEmpty()) {
                selectedMonth = availableMonths.iterator().next();
            } else {
                selectedMonth = new SimpleDateFormat("yyyy-MM").format(new Date());
                availableMonths.add(selectedMonth);
            }
        } else {
            selectedMonth = selectedMonth.trim();
        }

        // Kira purata bulanan bagi Reading, Writing & Counting (3 domain sebaris)
        double readSum = 0; int readCount = 0;
        double writeSum = 0; int writeCount = 0;
        double countSum = 0; int countCount = 0;

        Set<String> distinctDates = new LinkedHashSet<>();
        Set<String> readingTopics = new LinkedHashSet<>();
        Set<String> writingTopics = new LinkedHashSet<>();
        Set<String> countingTopics = new LinkedHashSet<>();
        List<String> commentsList = new ArrayList<>();

        String reportNote = "";
        HttpSession session = request.getSession(false);
        String adminSignature = (session != null && session.getAttribute("userName") != null)
                ? session.getAttribute("userName").toString()
                : "Eleanor Ward, Centre Principal";

        Integer lastTeacherId = null;

        for (Map.Entry<LocalDate, LearningProgress> entry : datedRecords.entrySet()) {
            LocalDate d = entry.getKey();
            String ym = String.format("%04d-%02d", d.getYear(), d.getMonthValue());
            if (!ym.equals(selectedMonth)) continue;

            LearningProgress lp = entry.getValue();
            distinctDates.add(d.toString());

            int rPct = (lp.getReadingRating() > 0) ? lp.getReadingRating() * 20 : 0;
            int wPct = (lp.getWritingRating() > 0) ? lp.getWritingRating() * 20 : 0;
            int cPct = (lp.getCountingRating() > 0) ? lp.getCountingRating() * 20 : 0;

            readSum += rPct; readCount++;
            writeSum += wPct; writeCount++;
            countSum += cPct; countCount++;

            if (lp.getReadingTopic() != null && !lp.getReadingTopic().trim().isEmpty()) {
                readingTopics.add(lp.getReadingTopic().trim());
            }
            if (lp.getWritingTopic() != null && !lp.getWritingTopic().trim().isEmpty()) {
                writingTopics.add(lp.getWritingTopic().trim());
            }
            if (lp.getCountingTopic() != null && !lp.getCountingTopic().trim().isEmpty()) {
                countingTopics.add(lp.getCountingTopic().trim());
            }

            if (reportNote.isEmpty() && lp.getHomeRecommendation() != null && !lp.getHomeRecommendation().trim().isEmpty()) {
                reportNote = lp.getHomeRecommendation().trim();
            }

            if (lp.getReadingComment() != null && !lp.getReadingComment().trim().isEmpty()) {
                commentsList.add("Reading: " + lp.getReadingComment().trim());
            }
            if (lp.getWritingComment() != null && !lp.getWritingComment().trim().isEmpty()) {
                commentsList.add("Writing: " + lp.getWritingComment().trim());
            }
            if (lp.getCountingComment() != null && !lp.getCountingComment().trim().isEmpty()) {
                commentsList.add("Counting: " + lp.getCountingComment().trim());
            }

            if (lp.getTeacherID() > 0) {
                lastTeacherId = lp.getTeacherID();
            }
        }

        if (lastTeacherId != null) {
            String tName = fetchTeacherNameById(lastTeacherId);
            if (tName != null && !tName.isBlank()) {
                adminSignature = tName;
            }
        }

        int readingScore  = (readCount > 0)  ? (int) Math.round(readSum / readCount)   : 0;
        int writingScore  = (writeCount > 0) ? (int) Math.round(writeSum / writeCount) : 0;
        int countingScore = (countCount > 0) ? (int) Math.round(countSum / countCount) : 0;

        int activeDomains = (readCount > 0 ? 1 : 0) + (writeCount > 0 ? 1 : 0) + (countCount > 0 ? 1 : 0);
        int overallScore  = (activeDomains > 0)
                ? (int) Math.round((double) (readingScore + writingScore + countingScore) / activeDomains)
                : 0;

        String masteryLevel = (overallScore >= 90) ? "Mastered Level"
                            : (overallScore >= 75) ? "Proficient Level"
                            : (overallScore >= 50) ? "Developing Level"
                            : "Needs Guidance";

        String[] monthsEn = {"January", "February", "March", "April", "May", "June",
                             "July", "August", "September", "October", "November", "December"};

        String selectedMonthLabel = formatMonthLabel(selectedMonth, monthsEn);

        if (reportNote.isEmpty()) {
            reportNote = !commentsList.isEmpty()
                    ? String.join(" | ", commentsList)
                    : "Demonstrating consistent enthusiasm in daily literacy circle and counting challenges across " +
                      Math.max(distinctDates.size(), 1) + " evaluation(s).";
        }

        String verificationId = String.format("KED-%s-REP-%04d-%s",
                selectedMonth.substring(0, 4),
                student.getStudentID(),
                selectedMonth.substring(5, 7));

        StringBuilder json = new StringBuilder("{");
        json.append("\"studentId\":").append(student.getStudentID()).append(",");
        json.append("\"studentName\":\"").append(esc(student.getStudentName())).append("\",");
        json.append("\"studentClass\":\"").append(esc(studentClassName)).append("\",");
        json.append("\"studentAge\":").append(student.getStudentAge() != null ? student.getStudentAge() : 5).append(",");
        json.append("\"selectedMonth\":\"").append(esc(selectedMonth)).append("\",");
        json.append("\"selectedMonthLabel\":\"").append(esc(selectedMonthLabel)).append("\",");
        json.append("\"weeksCount\":").append(distinctDates.size()).append(",");
        json.append("\"readingScore\":").append(readingScore).append(",");
        json.append("\"writingScore\":").append(writingScore).append(",");
        json.append("\"countingScore\":").append(countingScore).append(",");
        json.append("\"overallScore\":").append(overallScore).append(",");
        json.append("\"masteryLevel\":\"").append(esc(masteryLevel)).append("\",");
        json.append("\"reportNote\":\"").append(esc(reportNote)).append("\",");
        json.append("\"adminSignature\":\"").append(esc(adminSignature)).append("\",");
        json.append("\"verificationId\":\"").append(esc(verificationId)).append("\",");

        json.append("\"months\":[");
        int mIdx = 0;
        for (String mKey : availableMonths) {
            if (mIdx++ > 0) json.append(",");
            json.append("{\"value\":\"").append(esc(mKey)).append("\",\"label\":\"")
                .append(esc(formatMonthLabel(mKey, monthsEn))).append("\"}");
        }
        json.append("],");

        json.append("\"readingTopics\":").append(toJsonArray(readingTopics)).append(",");
        json.append("\"writingTopics\":").append(toJsonArray(writingTopics)).append(",");
        json.append("\"countingTopics\":").append(toJsonArray(countingTopics));
        json.append("}");

        out.print(json.toString());
    }

    private Student fetchStudentById(int studentId) {
        if (studentId <= 0) return null;
        String sql = "SELECT studentID, studentName, studentAge, parentID, classID, studentIC, studentGender " +
                     "FROM STUDENT WHERE studentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, studentId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    Student st = new Student();
                    st.setStudentID(rs.getInt("studentID"));
                    st.setStudentName(rs.getString("studentName"));
                    int age = rs.getInt("studentAge");
                    st.setStudentAge(rs.wasNull() ? null : age);
                    st.setParentID(rs.getInt("parentID"));
                    st.setClassID(rs.getInt("classID"));
                    st.setStudentIC(rs.getString("studentIC"));
                    st.setStudentGender(rs.getString("studentGender"));
                    return st;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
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

    private LocalDate parseDateSafe(String raw) {
        if (raw == null || raw.trim().isEmpty()) return null;
        String clean = raw.trim();
        if (clean.length() > 10 && (clean.charAt(10) == ' ' || clean.charAt(10) == 'T')) {
            clean = clean.substring(0, 10);
        }
        for (DateTimeFormatter fmt : DATE_PARSERS) {
            try {
                return LocalDate.parse(clean, fmt);
            } catch (Exception ignored) {}
        }
        return null;
    }

    private String formatMonthLabel(String ym, String[] monthsEn) {
        if (ym != null && ym.contains("-")) {
            String[] p = ym.split("-");
            try {
                int m = Integer.parseInt(p[1]);
                if (m >= 1 && m <= 12) return monthsEn[m - 1] + " " + p[0];
            } catch (Exception ignored) {}
        }
        return ym;
    }

    private String toJsonArray(Set<String> items) {
        StringBuilder sb = new StringBuilder("[");
        int i = 0;
        for (String s : items) {
            if (i++ > 0) sb.append(",");
            sb.append("\"").append(esc(s)).append("\"");
        }
        sb.append("]");
        return sb.toString();
    }

    private String esc(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\n", " ")
                .replace("\r", " ");
    }
}