import bean.LearningProgress;
import bean.Student;
import dao.StudentDAO;
import dao.LearningProgressDAO;
import util.DatabaseConnection;
import util.Lang;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;

@WebServlet("/RadarChartServlet")
public class RadarChartServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        String mode = request.getParameter("mode");
        boolean isAdminMode = "admin".equalsIgnoreCase(mode);
        request.setAttribute("isAdminMode", isAdminMode);

        try {
            if (isAdminMode) {
                List radarSeries = new ArrayList();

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

                String[] strokeColors = {"#D97706", "#6D28D9", "#0D9488", "#E11D48"};
                String[] fillColors   = {
                    "rgba(251, 191, 36, 0.24)",
                    "rgba(124, 58, 237, 0.22)",
                    "rgba(20, 184, 166, 0.24)",
                    "rgba(244, 63, 94, 0.20)"
                };
                String[] shapeTypes   = {"triangle", "circle", "square", "diamond"};

                try (Connection conn = DatabaseConnection.getConnection();
                     PreparedStatement ps = conn.prepareStatement(sqlRadar);
                     ResultSet rs = ps.executeQuery()) {

                    int idx = 0;
                    while (rs.next() && idx < 4) {
                        double rVal = rs.getDouble("avgRead");
                        double wVal = rs.getDouble("avgWrite");
                        double cVal = rs.getDouble("avgCount");

                        if (rVal > 0 || wVal > 0 || cVal > 0) {
                            String cname = rs.getString("className");
                            HashMap sr = new HashMap();
                            sr.put("shortName", shortClassLabel(cname));
                            sr.put("fullName", cname);
                            sr.put("read", rVal);
                            sr.put("write", wVal);
                            sr.put("count", cVal);
                            sr.put("stroke", strokeColors[idx % strokeColors.length]);
                            sr.put("fill", fillColors[idx % fillColors.length]);
                            sr.put("shape", shapeTypes[idx % shapeTypes.length]);
                            radarSeries.add(sr);
                            idx++;
                        }
                    }
                }

                request.setAttribute("radarSeries", radarSeries);
                request.setAttribute("targetScale", 4);

            } else {
                int studentID = 1;
                String studentIdParam = request.getParameter("studentId");
                if (studentIdParam != null && !studentIdParam.trim().isEmpty()) {
                    studentID = Integer.parseInt(studentIdParam.trim());
                }

                StudentDAO studentDAO = new StudentDAO();
                Student student = studentDAO.getStudentById(studentID);

                if (student != null) {
                    LearningProgressDAO progressDAO = new LearningProgressDAO();
                    List progressList = progressDAO.getProgressByStudentId(studentID);

                    int totalLogs = (progressList != null) ? progressList.size() : 0;
                    boolean isNewStudent = (totalLogs == 0);

                    // 0 = belum ada penilaian
                    int readingScale = 0;
                    int writingScale = 0;
                    int countingScale = 0;

                    if (!isNewStudent) {
                        LearningProgress latest = (LearningProgress) progressList.get(0);
                        readingScale = clampScale(latest.getReadingRating(), 0);
                        writingScale = clampScale(latest.getWritingRating(), 0);
                        countingScale = clampScale(latest.getCountingRating(), 0);
                    }

                    double classReadingRadar = 0;
                    double classWritingRadar = 0;
                    double classCountingRadar = 0;

                    // Purata kelas murid ini sahaja (purata setiap murid dahulu, kemudian purata kelas)
                    String sqlClassAvg = "SELECT " +
                            "NVL(AVG(avgR), 0) * 2.0 AS avg_read_radar, " +
                            "NVL(AVG(avgW), 0) * 2.0 AS avg_write_radar, " +
                            "NVL(AVG(avgC), 0) * 2.0 AS avg_count_radar " +
                            "FROM (SELECT s.studentID, " +
                            "             AVG(NULLIF(lp.readingRating, 0)) AS avgR, " +
                            "             AVG(NULLIF(lp.writingRating, 0)) AS avgW, " +
                            "             AVG(NULLIF(lp.countingRating, 0)) AS avgC " +
                            "      FROM STUDENT s JOIN LEARNINGPROGRESS lp ON lp.studentID = s.studentID " +
                            "      WHERE s.classID = ? GROUP BY s.studentID)";

                    try (Connection conn = DatabaseConnection.getConnection();
                         PreparedStatement ps = conn.prepareStatement(sqlClassAvg)) {
                        ps.setInt(1, student.getClassID());
                        try (ResultSet rs = ps.executeQuery()) {
                            if (rs.next()) {
                                classReadingRadar = rs.getDouble("avg_read_radar");
                                classWritingRadar = rs.getDouble("avg_write_radar");
                                classCountingRadar = rs.getDouble("avg_count_radar");
                            }
                        }
                    }

                    int age = student.getStudentAge();
                    int targetScale = age >= 6 ? 5 : (age == 5 ? 4 : 3);
                    double targetRadarValue = targetScale * 2.0;

                    int gapCount = 0;
                    if (readingScale < targetScale) gapCount++;
                    if (writingScale < targetScale) gapCount++;
                    if (countingScale < targetScale) gapCount++;

                    request.setAttribute("isNewStudent", isNewStudent);
                    request.setAttribute("student", student);
                    request.setAttribute("readingScale", readingScale);
                    request.setAttribute("writingScale", writingScale);
                    request.setAttribute("countingScale", countingScale);

                    request.setAttribute("classReadingRadar", classReadingRadar);
                    request.setAttribute("classWritingRadar", classWritingRadar);
                    request.setAttribute("classCountingRadar", classCountingRadar);

                    request.setAttribute("targetScale", targetScale);
                    request.setAttribute("targetRadarValue", targetRadarValue);
                    request.setAttribute("gapCount", gapCount);
                    request.setAttribute("hasGap", gapCount > 0);
                } else {
                    request.setAttribute("errorMessage", Lang.t(request, "Student record not found.", "Rekod murid tidak dijumpai dalam pangkalan data."));
                }
            }

        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", Lang.t(request, "The data could not be loaded.", "Ralat sistem semasa memuatkan data pangkalan data."));
        }

        request.getRequestDispatcher("radarChart.jsp").forward(request, response);
    }

    private int clampScale(int val, int fallback) {
        if (val < 1 || val > 5) return fallback;
        return val;
    }

    private String shortClassLabel(String className) {
        if (className == null) return "";
        return className.replaceAll("(?i)Kindergarten\\s*", "").trim();
    }
}