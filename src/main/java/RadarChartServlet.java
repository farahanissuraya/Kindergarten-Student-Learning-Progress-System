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
                    "SELECT c.classID, c.className, " +
                    "       ROUND(AVG(lp.readingRating), 1) AS avgRead, " +
                    "       ROUND(AVG(lp.writingRating), 1) AS avgWrite, " +
                    "       ROUND(AVG(lp.countingRating), 1) AS avgCount " +
                    "FROM CLASS c " +
                    "LEFT JOIN STUDENT s ON s.classID = c.classID " +
                    "LEFT JOIN LEARNINGPROGRESS lp ON lp.studentID = s.studentID " +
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
                            sr.put("read", rVal > 0 ? rVal : 3.0);
                            sr.put("write", wVal > 0 ? wVal : 3.0);
                            sr.put("count", cVal > 0 ? cVal : 3.5);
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

                    int readingScale = 3;
                    int writingScale = 3;
                    int countingScale = 4;

                    if (!isNewStudent) {
                        LearningProgress latest = (LearningProgress) progressList.get(0);
                        readingScale = clampScale(latest.getReadingRating(), 3);
                        writingScale = clampScale(latest.getWritingRating(), 3);
                        countingScale = clampScale(latest.getCountingRating(), 4);
                    }

                    double classReadingRadar = 7.2;
                    double classWritingRadar = 6.4;
                    double classCountingRadar = 7.6;

                    String sqlClassAvg = "SELECT " +
                            "NVL(AVG(readingRating), 3.6) * 2.0 AS avg_read_radar, " +
                            "NVL(AVG(writingRating), 3.2) * 2.0 AS avg_write_radar, " +
                            "NVL(AVG(countingRating), 3.8) * 2.0 AS avg_count_radar " +
                            "FROM LEARNINGPROGRESS";

                    try (Connection conn = DatabaseConnection.getConnection();
                         PreparedStatement ps = conn.prepareStatement(sqlClassAvg);
                         ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            classReadingRadar = rs.getDouble("avg_read_radar");
                            classWritingRadar = rs.getDouble("avg_write_radar");
                            classCountingRadar = rs.getDouble("avg_count_radar");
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