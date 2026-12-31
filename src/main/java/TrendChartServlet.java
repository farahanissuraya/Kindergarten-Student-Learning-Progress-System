import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.List;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import util.DatabaseConnection;

@WebServlet("/TrendChartServlet")
public class TrendChartServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        int studentId = 301;
        String sidParam = request.getParameter("studentId");
        if (sidParam == null || sidParam.isBlank()) {
            sidParam = request.getParameter("studentID");
        }
        if (sidParam != null && !sidParam.isBlank()) {
            try {
                studentId = Integer.parseInt(sidParam.trim().replaceAll("\\D+", ""));
            } catch (Exception ignored) {}
        }

        List<String> weekLabelsList = new ArrayList<>();
        List<String> weekDatesList = new ArrayList<>();
        List<Double> rawReading = new ArrayList<>();
        List<Double> rawWriting = new ArrayList<>();
        List<Double> rawCounting = new ArrayList<>();

        // Ambil purata rating sebenar (Skala 1 - 5) mengikut minggu dari Oracle
        String sql = "SELECT * FROM (" +
                     "  SELECT TRUNC(progressDate, 'IW') AS weekStart, " +
                     "         TO_CHAR(TRUNC(progressDate, 'IW'), 'DD Mon YYYY') AS weekLabelDate, " +
                     "         ROUND(AVG(NULLIF(readingRating, 0)), 1) AS r_rate, " +
                     "         ROUND(AVG(NULLIF(writingRating, 0)), 1) AS w_rate, " +
                     "         ROUND(AVG(NULLIF(countingRating, 0)), 1) AS c_rate " +
                     "  FROM LEARNINGPROGRESS " +
                     "  WHERE studentID = ? AND progressDate IS NOT NULL " +
                     "  GROUP BY TRUNC(progressDate, 'IW') " +
                     "  ORDER BY weekStart DESC" +
                     ") WHERE ROWNUM <= 7 " +
                     "ORDER BY weekStart ASC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, studentId);

            try (ResultSet rs = pstmt.executeQuery()) {
                int weekIndex = 1;
                while (rs.next()) {
                    double rVal = Math.max(0.0, Math.min(5.0, rs.getDouble("r_rate")));
                    double wVal = Math.max(0.0, Math.min(5.0, rs.getDouble("w_rate")));
                    double cVal = Math.max(0.0, Math.min(5.0, rs.getDouble("c_rate")));

                    weekLabelsList.add("W" + weekIndex);
                    weekDatesList.add(rs.getString("weekLabelDate"));
                    rawReading.add(rVal);
                    rawWriting.add(wVal);
                    rawCounting.add(cVal);
                    weekIndex++;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        // Papar sekurang-kurangnya 4 slot minggu (W1 - W4) supaya graf tersusun dari kiri
        int recordedWeeks = rawReading.size();
        int displaySlots = Math.max(4, recordedWeeks);

        String[] weekLabels = new String[displaySlots];
        String[] weekDates = new String[displaySlots];
        double[] readingData = new double[displaySlots];
        double[] writingData = new double[displaySlots];
        double[] countingData = new double[displaySlots];

        for (int i = 0; i < displaySlots; i++) {
            if (i < recordedWeeks) {
                weekLabels[i] = weekLabelsList.get(i);
                weekDates[i] = weekDatesList.get(i);
                readingData[i] = rawReading.get(i);
                writingData[i] = rawWriting.get(i);
                countingData[i] = rawCounting.get(i);
            } else {
                weekLabels[i] = "W" + (i + 1);
                weekDates[i] = "Tiada rekod lagi";
                readingData[i] = -1; // Penanda minggu belum ada rekod
                writingData[i] = -1;
                countingData[i] = -1;
            }
        }

        request.setAttribute("recordedWeeks", recordedWeeks);
        request.setAttribute("weekLabels", weekLabels);
        request.setAttribute("weekDates", weekDates);
        request.setAttribute("readingData", readingData);
        request.setAttribute("writingData", writingData);
        request.setAttribute("countingData", countingData);

        request.getRequestDispatcher("trendChart.jsp").forward(request, response);
    }
}