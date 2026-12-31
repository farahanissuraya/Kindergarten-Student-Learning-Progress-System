package dao;

import bean.LearningProgress;
import bean.Student;
import util.DatabaseConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class LearningProgressDAO {

    // ==========================================
    // FORMULA PERATUS (satu formula untuk semua halaman)
    //   Peratus = purata skor (Membaca, Menulis, Mengira) x 20
    //   Contoh: skor 4, 3, 5 -> purata 4.0 -> 80%
    //   Skor kosong (belum dinilai) tidak dikira dalam purata.
    // ==========================================
    public static double percentage(int reading, int writing, int counting) {
        int sum = 0;
        int assessed = 0;
        for (int score : new int[] {reading, writing, counting}) {
            if (score > 0) {
                sum += score;
                assessed++;
            }
        }
        return assessed == 0 ? 0.0 : Math.round(sum * 200.0 / assessed) / 10.0;
    }

    /** Formula yang sama dalam SQL. Hasilnya NULL jika tiada skor, jadi AVG akan abaikan rekod itu. */
    public static final String PERCENT_SQL =
            "((NVL(readingRating, 0) + NVL(writingRating, 0) + NVL(countingRating, 0)) * 20 / " +
            "NULLIF(SIGN(NVL(readingRating, 0)) + SIGN(NVL(writingRating, 0)) + SIGN(NVL(countingRating, 0)), 0))";

    // Kaedah bantuan untuk memetakan ResultSet ke objek LearningProgress
    private LearningProgress mapRowToProgress(ResultSet rs, String dateColName) throws SQLException {
        LearningProgress progress = new LearningProgress();
        progress.setProgressID(rs.getInt("progressID"));
        progress.setStudentID(rs.getInt("studentID"));
        progress.setTeacherID(rs.getInt("teacherID"));
        progress.setProgressDate(rs.getString(dateColName));

        progress.setReadingTopic(rs.getString("readingTopic"));
        progress.setReadingRating(rs.getInt("readingRating"));
        progress.setReadingStatus(rs.getString("readingStatus"));
        progress.setReadingComment(rs.getString("readingComment"));

        progress.setWritingTopic(rs.getString("writingTopic"));
        progress.setWritingRating(rs.getInt("writingRating"));
        progress.setWritingStatus(rs.getString("writingStatus"));
        progress.setWritingComment(rs.getString("writingComment"));

        progress.setCountingTopic(rs.getString("countingTopic"));
        progress.setCountingRating(rs.getInt("countingRating"));
        progress.setCountingStatus(rs.getString("countingStatus"));
        progress.setCountingComment(rs.getString("countingComment"));

        // Dikira semula daripada skor, bukan nilai lama yang disimpan dalam database
        progress.setProgressPercentage(percentage(
                progress.getReadingRating(), progress.getWritingRating(), progress.getCountingRating()));
        progress.setHomeRecommendation(rs.getString("homeRecommendation"));
        return progress;
    }

    // ==========================================
    // 1. TAMBAH REKOD KEMAJUAN (CREATE - 3 DOMAIN SERENTAK)
    // ==========================================
    public boolean addLearningProgress(LearningProgress progress) throws Exception {
        return addProgress(progress);
    }

    public boolean addProgress(LearningProgress progress) throws Exception {
        String sql;
        if (progress.getProgressID() > 0) {
            sql = "INSERT INTO LEARNINGPROGRESS (" +
                  "progressID, studentID, teacherID, progressDate, " +
                  "readingTopic, readingRating, readingStatus, readingComment, " +
                  "writingTopic, writingRating, writingStatus, writingComment, " +
                  "countingTopic, countingRating, countingStatus, countingComment, " +
                  "progressPercentage, homeRecommendation) " +
                  "VALUES (?, ?, ?, TO_DATE(?, 'dd-MM-yyyy'), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
        } else {
            sql = "INSERT INTO LEARNINGPROGRESS (" +
                  "progressID, studentID, teacherID, progressDate, " +
                  "readingTopic, readingRating, readingStatus, readingComment, " +
                  "writingTopic, writingRating, writingStatus, writingComment, " +
                  "countingTopic, countingRating, countingStatus, countingComment, " +
                  "progressPercentage, homeRecommendation) " +
                  "VALUES ((SELECT NVL(MAX(progressID), 100) + 1 FROM LEARNINGPROGRESS), ?, ?, TO_DATE(?, 'dd-MM-yyyy'), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
        }

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            int idx = 1;
            if (progress.getProgressID() > 0) {
                pstmt.setInt(idx++, progress.getProgressID());
            }
            pstmt.setInt(idx++, progress.getStudentID());
            pstmt.setInt(idx++, progress.getTeacherID() > 0 ? progress.getTeacherID() : 102);

            String dateStr = (progress.getProgressDate() != null && !progress.getProgressDate().trim().isEmpty())
                             ? progress.getProgressDate()
                             : new java.text.SimpleDateFormat("dd-MM-yyyy").format(new java.util.Date());
            pstmt.setString(idx++, dateStr);

            pstmt.setString(idx++, progress.getReadingTopic());
            pstmt.setInt(idx++, progress.getReadingRating() > 0 ? progress.getReadingRating() : 1);
            pstmt.setString(idx++, progress.getReadingStatus());
            pstmt.setString(idx++, progress.getReadingComment());

            pstmt.setString(idx++, progress.getWritingTopic());
            pstmt.setInt(idx++, progress.getWritingRating() > 0 ? progress.getWritingRating() : 1);
            pstmt.setString(idx++, progress.getWritingStatus());
            pstmt.setString(idx++, progress.getWritingComment());

            pstmt.setString(idx++, progress.getCountingTopic());
            pstmt.setInt(idx++, progress.getCountingRating() > 0 ? progress.getCountingRating() : 1);
            pstmt.setString(idx++, progress.getCountingStatus());
            pstmt.setString(idx++, progress.getCountingComment());

            pstmt.setDouble(idx++, percentage(
                    progress.getReadingRating(), progress.getWritingRating(), progress.getCountingRating()));
            pstmt.setString(idx++, progress.getHomeRecommendation());

            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            System.err.println("Ralat addLearningProgress: " + e.getMessage());
            e.printStackTrace();
        }
        return false;
    }

    // ==========================================
    // 2. DAPATKAN REKOD PENILAIAN MURID (READ)
    // ==========================================
    public List<LearningProgress> getProgressByStudentId(int studentID) throws Exception {
        List<LearningProgress> list = new ArrayList<>();
        String sql = "SELECT progressID, studentID, teacherID, " +
                     "TO_CHAR(progressDate, 'dd-MM-yyyy') AS formattedDate, " +
                     "readingTopic, NVL(readingRating, 0) AS readingRating, readingStatus, readingComment, " +
                     "writingTopic, NVL(writingRating, 0) AS writingRating, writingStatus, writingComment, " +
                     "countingTopic, NVL(countingRating, 0) AS countingRating, countingStatus, countingComment, " +
                     "progressPercentage, homeRecommendation " +
                     "FROM LEARNINGPROGRESS " +
                     "WHERE studentID = ? " +
                     "ORDER BY progressDate DESC, progressID DESC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, studentID);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRowToProgress(rs, "formattedDate"));
                }
            }
        } catch (SQLException e) {
            System.err.println("Ralat getProgressByStudentId: " + e.getMessage());
            e.printStackTrace();
        }
        return list;
    }

    // ==========================================
    // 3. KEMAS KINI REKOD KEMAJUAN (UPDATE)
    // ==========================================
    public boolean updateLearningProgress(LearningProgress progress) throws Exception {
        return updateProgress(progress);
    }

    public boolean updateProgress(LearningProgress progress) throws Exception {
        String sql = "UPDATE LEARNINGPROGRESS SET " +
                     "progressDate = TO_DATE(?, 'dd-MM-yyyy'), teacherID = ?, " +
                     "readingTopic = ?, readingRating = ?, readingStatus = ?, readingComment = ?, " +
                     "writingTopic = ?, writingRating = ?, writingStatus = ?, writingComment = ?, " +
                     "countingTopic = ?, countingRating = ?, countingStatus = ?, countingComment = ?, " +
                     "progressPercentage = ?, homeRecommendation = ? " +
                     "WHERE progressID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setString(1, progress.getProgressDate());
            pstmt.setInt(2, progress.getTeacherID() > 0 ? progress.getTeacherID() : 102);

            pstmt.setString(3, progress.getReadingTopic());
            pstmt.setInt(4, progress.getReadingRating());
            pstmt.setString(5, progress.getReadingStatus());
            pstmt.setString(6, progress.getReadingComment());

            pstmt.setString(7, progress.getWritingTopic());
            pstmt.setInt(8, progress.getWritingRating());
            pstmt.setString(9, progress.getWritingStatus());
            pstmt.setString(10, progress.getWritingComment());

            pstmt.setString(11, progress.getCountingTopic());
            pstmt.setInt(12, progress.getCountingRating());
            pstmt.setString(13, progress.getCountingStatus());
            pstmt.setString(14, progress.getCountingComment());

            pstmt.setDouble(15, percentage(
                    progress.getReadingRating(), progress.getWritingRating(), progress.getCountingRating()));
            pstmt.setString(16, progress.getHomeRecommendation());
            pstmt.setInt(17, progress.getProgressID());

            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            System.err.println("Ralat updateLearningProgress: " + e.getMessage());
            e.printStackTrace();
        }
        return false;
    }

    // ==========================================
    // 4. PADAM REKOD KEMAJUAN (DELETE)
    // ==========================================
    public boolean deleteLearningProgress(int progressID) throws Exception {
        return deleteProgress(progressID);
    }

    public boolean deleteProgress(int progressID) throws Exception {
        String sql = "DELETE FROM LEARNINGPROGRESS WHERE progressID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, progressID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            System.err.println("Ralat deleteLearningProgress: " + e.getMessage());
            e.printStackTrace();
        }
        return false;
    }

    // ==========================================
    // 5. KOD TAMBAHAN UNTUK STUDENT DIRECTORY
    // ==========================================
    public Map<Integer, Double> getAvgProgressMap() throws Exception {
        Map<Integer, Double> progressMap = new HashMap<>();
        String sql = "SELECT studentID, NVL(AVG(" + PERCENT_SQL + "), 0) AS avgProgress FROM LEARNINGPROGRESS GROUP BY studentID";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                progressMap.put(rs.getInt("studentID"), Math.round(rs.getDouble("avgProgress") * 10.0) / 10.0);
            }
        } catch (Exception e) {
            System.err.println("Ralat getAvgProgressMap: " + e.getMessage());
            e.printStackTrace();
        }
        return progressMap;
    }

    /** Purata skor sebenar setiap murid: {membaca, menulis, mengira}. Skor 0 (belum dinilai) tidak dikira. */
    public Map<Integer, double[]> getDomainAvgMap() {
        Map<Integer, double[]> domainMap = new HashMap<>();
        String sql = "SELECT studentID, " +
                     "NVL(AVG(NULLIF(readingRating, 0)), 0) AS avgRead, " +
                     "NVL(AVG(NULLIF(writingRating, 0)), 0) AS avgWrite, " +
                     "NVL(AVG(NULLIF(countingRating, 0)), 0) AS avgCount " +
                     "FROM LEARNINGPROGRESS GROUP BY studentID";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                domainMap.put(rs.getInt("studentID"), new double[] {
                    rs.getDouble("avgRead"), rs.getDouble("avgWrite"), rs.getDouble("avgCount")
                });
            }
        } catch (Exception e) {
            System.err.println("Ralat getDomainAvgMap: " + e.getMessage());
            e.printStackTrace();
        }
        return domainMap;
    }

    public int getTotalLogsCount() {
        String sql = "SELECT COUNT(*) FROM LEARNINGPROGRESS";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            if (rs.next()) {
                return rs.getInt(1);
            }
        } catch (Exception e) {
            System.err.println("Ralat getTotalLogsCount: " + e.getMessage());
            e.printStackTrace();
        }
        return 0;
    }

    // ==========================================
    // 6. DAPATKAN SKALA DOMAIN MURID DARI DATABASE
    // ==========================================
    public int getDomainScale(int studentID, String domainName) {
        int scale = 1;
        String colName = "readingRating";
        if (domainName != null) {
            String d = domainName.trim().toLowerCase();
            if (d.contains("writ")) colName = "writingRating";
            else if (d.contains("count")) colName = "countingRating";
        }

        String sql = "SELECT NVL(" + colName + ", 1) AS domainRating " +
                     "FROM LEARNINGPROGRESS " +
                     "WHERE studentID = ? AND " + colName + " IS NOT NULL " +
                     "ORDER BY progressDate DESC, progressID DESC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, studentID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    scale = rs.getInt("domainRating");
                }
            }
        } catch (Exception e) {
            System.err.println("Ralat getDomainScale: " + e.getMessage());
        }
        return scale;
    }

    // ==========================================
    // 7. DAPATKAN PURATA KELAS DARI DATABASE (DYNAMIC)
    // ==========================================
    public double getClassAverageScale(String domainName) {
        double avgRadarValue = 0.0;
        String colName = "readingRating";
        if (domainName != null) {
            String d = domainName.trim().toLowerCase();
            if (d.contains("writ")) colName = "writingRating";
            else if (d.contains("count")) colName = "countingRating";
        }

        String sql = "SELECT NVL(AVG(" + colName + ") * 2.0, 0.0) AS classAvgRadar " +
                     "FROM LEARNINGPROGRESS " +
                     "WHERE " + colName + " IS NOT NULL";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {

            if (rs.next()) {
                avgRadarValue = Math.round(rs.getDouble("classAvgRadar") * 10.0) / 10.0;
            }
        } catch (Exception e) {
            System.err.println("Ralat getClassAverageScale: " + e.getMessage());
            e.printStackTrace();
        }
        return avgRadarValue;
    }

    // ==========================================
    // 8. KAEDAH UNTUK LAPORAN PENUH (REPORT DETAIL)
    // ==========================================
    public Student getStudentById(int studentID) {
        Student st = null;
        String sql = "SELECT s.studentID, s.studentName, s.studentAge, s.parentID, s.classID, c.className " +
                     "FROM STUDENT s " +
                     "LEFT JOIN CLASS c ON s.classID = c.classID " +
                     "WHERE s.studentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, studentID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    st = new Student();
                    st.setStudentID(rs.getInt("studentID"));
                    st.setStudentName(rs.getString("studentName"));
                    st.setStudentAge(rs.getInt("studentAge"));
                    st.setParentID(rs.getInt("parentID"));
                    st.setClassID(rs.getInt("classID"));
                }
            }
        } catch (Exception e) {
            System.err.println("Ralat getStudentById: " + e.getMessage());
            e.printStackTrace();
        }
        return st;
    }

    public String getLatestReportDate(int studentID) {
        String sql = "SELECT TO_CHAR(MAX(progressDate), 'dd-MM-yyyy') AS latestDate " +
                     "FROM LEARNINGPROGRESS WHERE studentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, studentID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next() && rs.getString("latestDate") != null) {
                    return rs.getString("latestDate");
                }
            }
        } catch (Exception e) {
            System.err.println("Ralat getLatestReportDate: " + e.getMessage());
            e.printStackTrace();
        }
        return null;
    }

    public List<LearningProgress> getRecordsByStudentAndDate(int studentID, String reportDate) {
        List<LearningProgress> list = new ArrayList<>();
        String sql = "SELECT progressID, studentID, teacherID, " +
                     "TO_CHAR(progressDate, 'dd-MM-yyyy') AS formattedDate, " +
                     "readingTopic, NVL(readingRating, 0) AS readingRating, readingStatus, readingComment, " +
                     "writingTopic, NVL(writingRating, 0) AS writingRating, writingStatus, writingComment, " +
                     "countingTopic, NVL(countingRating, 0) AS countingRating, countingStatus, countingComment, " +
                     "progressPercentage, homeRecommendation " +
                     "FROM LEARNINGPROGRESS " +
                     "WHERE studentID = ? AND TO_CHAR(progressDate, 'dd-MM-yyyy') = ? " +
                     "ORDER BY progressID DESC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, studentID);
            pstmt.setString(2, reportDate);

            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRowToProgress(rs, "formattedDate"));
                }
            }
        } catch (Exception e) {
            System.err.println("Ralat getRecordsByStudentAndDate: " + e.getMessage());
            e.printStackTrace();
        }
        return list;
    }

    public List<LearningProgress> getRecordsByStudentId(int studentID) {
        List<LearningProgress> list = new ArrayList<>();
        String sql = "SELECT progressID, studentID, teacherID, " +
                     "TO_CHAR(progressDate, 'yyyy-MM-dd') AS isoDate, " +
                     "readingTopic, NVL(readingRating, 0) AS readingRating, readingStatus, readingComment, " +
                     "writingTopic, NVL(writingRating, 0) AS writingRating, writingStatus, writingComment, " +
                     "countingTopic, NVL(countingRating, 0) AS countingRating, countingStatus, countingComment, " +
                     "progressPercentage, homeRecommendation " +
                     "FROM LEARNINGPROGRESS " +
                     "WHERE studentID = ? " +
                     "ORDER BY progressDate DESC, progressID DESC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, studentID);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRowToProgress(rs, "isoDate"));
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }
}