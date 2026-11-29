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

        List<Integer> rawReading = new ArrayList<>();
        List<Integer> rawWriting = new ArrayList<>();
        List<Integer> rawCounting = new ArrayList<>();

        String sql = "SELECT NVL(readingRating, 0) AS r_rate, " +
                     "NVL(writingRating, 0) AS w_rate, " +
                     "NVL(countingRating, 0) AS c_rate " +
                     "FROM LEARNINGPROGRESS " +
                     "WHERE studentID = ? " +
                     "ORDER BY progressDate ASC, progressID ASC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, studentId);

            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    // Tukar skala 1-5 kepada skala graf 0-40 (1 skala = 8 mata)
                    int rPts = Math.max(0, Math.min(40, rs.getInt("r_rate") * 8));
                    int wPts = Math.max(0, Math.min(40, rs.getInt("w_rate") * 8));
                    int cPts = Math.max(0, Math.min(40, rs.getInt("c_rate") * 8));

                    rawReading.add(rPts);
                    rawWriting.add(wPts);
                    rawCounting.add(cPts);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        int[] readingData = new int[7];
        int[] writingData = new int[7];
        int[] countingData = new int[7];

        if (!rawReading.isEmpty()) {
            int total = rawReading.size();
            for (int i = 0; i < 7; i++) {
                // Petakan rekod sedia ada ke 7 checkpoint (01 - 07)
                int srcIdx = (total == 1) ? 0 : (int) Math.round(((double) i / 6.0) * (total - 1));
                srcIdx = Math.max(0, Math.min(total - 1, srcIdx));

                readingData[i] = rawReading.get(srcIdx);
                writingData[i] = rawWriting.get(srcIdx);
                countingData[i] = rawCounting.get(srcIdx);
            }
        } else {
            readingData = new int[]{15, 22, 26, 30, 32, 36, 38};
            writingData = new int[]{10, 16, 20, 24, 28, 30, 34};
            countingData = new int[]{22, 28, 32, 36, 38, 40, 40};
        }

        request.setAttribute("readingData", readingData);
        request.setAttribute("writingData", writingData);
        request.setAttribute("countingData", countingData);

        request.getRequestDispatcher("trendChart.jsp").forward(request, response);
    }
}