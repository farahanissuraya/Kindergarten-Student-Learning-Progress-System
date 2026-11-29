import bean.LearningProgress;
import bean.Student;
import dao.StudentDAO;
import dao.LearningProgressDAO;
import util.DatabaseConnection;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.List;

@WebServlet("/RadarChartServlet")
public class RadarChartServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        try {
            int studentID = 1;
            String studentIdParam = request.getParameter("studentId");
            if (studentIdParam != null && !studentIdParam.trim().isEmpty()) {
                studentID = Integer.parseInt(studentIdParam.trim());
            }

            // 1. Tarik Data Sebenar Murid dari Database
            StudentDAO studentDAO = new StudentDAO();
            Student student = studentDAO.getStudentById(studentID);

            if (student != null) {
                LearningProgressDAO progressDAO = new LearningProgressDAO();
                List<LearningProgress> progressList = progressDAO.getProgressByStudentId(studentID);

                int totalLogs = (progressList != null) ? progressList.size() : 0;
                boolean isNewStudent = (totalLogs == 0);

                // 2. Ambil skala terkini murid daripada rekod pertama (terbaharu)
                int readingScale = 3;
                int writingScale = 3;
                int countingScale = 4;

                if (!isNewStudent) {
                    LearningProgress latest = progressList.get(0);
                    readingScale = clampScale(latest.getReadingRating(), 3);
                    writingScale = clampScale(latest.getWritingRating(), 3);
                    countingScale = clampScale(latest.getCountingRating(), 4);
                }

                // 3. Tarik Purata Kelas Sebenar dari LEARNINGPROGRESS (diskalakan 0-10 untuk koordinat radar)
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

                // 4. Kirakan Sasaran Umur mengikut umur murid dalam Database
                int age = student.getStudentAge();
                int targetScale = age >= 6 ? 5 : (age == 5 ? 4 : 3);
                double targetRadarValue = targetScale * 2.0;

                // Semak jurang perkembangan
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
                request.setAttribute("errorMessage", "Rekod murid tidak dijumpai dalam pangkalan data.");
            }

        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Ralat sistem semasa memuatkan data pangkalan data.");
        }

        request.getRequestDispatcher("radarChart.jsp").forward(request, response);
    }

    private int clampScale(int val, int fallback) {
        if (val < 1 || val > 5) return fallback;
        return val;
    }
}