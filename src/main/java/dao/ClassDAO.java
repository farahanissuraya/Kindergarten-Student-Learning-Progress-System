package dao;

import bean.Class;
import util.DatabaseConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Akses jadual CLASS untuk bahagian Kelas (admin).
 * teacherID = 0 dalam bean bermaksud "tiada guru" (NULL dalam database).
 */
public class ClassDAO {

    /** Had murid bagi setiap kelas. Tukar nombor ini sahaja jika had berubah. */
    public static final int MAX_STUDENTS = 15;

    // ================= TAMBAH KELAS =================
    public boolean addClass(Class clazz) throws Exception {
        String sql = "INSERT INTO CLASS (classID, className, academicYear, teacherID) " +
                     "VALUES ((SELECT NVL(MAX(classID), 0) + 1 FROM CLASS), ?, ?, ?)";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setString(1, clazz.getClassName());
            pstmt.setInt(2, clazz.getAcademicYear());
            if (clazz.getTeacherID() > 0) {
                pstmt.setInt(3, clazz.getTeacherID());
            } else {
                pstmt.setNull(3, Types.INTEGER);
            }
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    // ================= BACA KELAS =================
    /** Semua kelas, bersama bilangan murid. */
    public List<Class> getAllClasses() throws Exception {
        List<Class> list = new ArrayList<>();
        String sql = "SELECT c.classID, c.className, c.academicYear, c.teacherID, " +
                     "(SELECT COUNT(*) FROM STUDENT s WHERE s.classID = c.classID) AS studentCount " +
                     "FROM CLASS c " +
                     "ORDER BY c.className ASC";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                Class clazz = new Class();
                clazz.setClassID(rs.getInt("classID"));
                clazz.setClassName(rs.getString("className"));
                clazz.setAcademicYear(rs.getInt("academicYear"));
                clazz.setTeacherID(rs.getInt("teacherID")); // NULL -> 0
                clazz.setStudentCount(rs.getInt("studentCount"));
                list.add(clazz);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    public Class getClassById(int classID) throws Exception {
        for (Class c : getAllClasses()) {
            if (c.getClassID() == classID) return c;
        }
        return null;
    }

    /** Bilangan murid yang berdaftar dalam satu kelas sekarang. */
    public int countStudents(int classID) throws Exception {
        String sql = "SELECT COUNT(*) FROM STUDENT WHERE classID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, classID);
            try (ResultSet rs = pstmt.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /** Kelas penuh jika bilangan murid sudah mencapai had. */
    public boolean isFull(int classID) throws Exception {
        return countStudents(classID) >= MAX_STUDENTS;
    }

    /** Semak sama ada nama kelas sudah wujud untuk tahun yang sama. */
    public boolean nameExists(String className, int academicYear) throws Exception {
        return nameExists(className, academicYear, 0);
    }

    /** Sama seperti di atas, tetapi abaikan kelas exceptClassID (kelas yang sedang diedit). */
    public boolean nameExists(String className, int academicYear, int exceptClassID) throws Exception {
        String sql = "SELECT COUNT(*) FROM CLASS WHERE UPPER(TRIM(className)) = UPPER(TRIM(?)) AND academicYear = ? AND classID <> ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, className);
            pstmt.setInt(2, academicYear);
            pstmt.setInt(3, exceptClassID);
            try (ResultSet rs = pstmt.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        }
    }

    /** Semak sama ada guru ini sudah mengendalikan sekurang-kurangnya satu kelas. */
    public boolean teacherHasClass(int teacherID) throws Exception {
        String sql = "SELECT COUNT(*) FROM CLASS WHERE teacherID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, teacherID);
            try (ResultSet rs = pstmt.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        }
    }

    // ================= EDIT DAN PADAM KELAS =================
    public boolean updateClass(int classID, String className, int academicYear) throws Exception {
        String sql = "UPDATE CLASS SET className = ?, academicYear = ? WHERE classID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, className);
            pstmt.setInt(2, academicYear);
            pstmt.setInt(3, classID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    /** Padam kelas yang kosong sahaja. Kelas yang masih ada murid tidak akan dipadam. */
    public boolean deleteClass(int classID) throws Exception {
        String sql = "DELETE FROM CLASS WHERE classID = ? AND NOT EXISTS (SELECT 1 FROM STUDENT WHERE classID = ?)";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, classID);
            pstmt.setInt(2, classID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    // ================= TUKAR GURU KELAS =================
    public boolean changeTeacher(int classID, int teacherID) throws Exception {
        String sql = "UPDATE CLASS SET teacherID = ? WHERE classID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, teacherID);
            pstmt.setInt(2, classID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    /**
     * Dua guru bertukar kelas sesama sendiri.
     * Guna satu UPDATE sahaja supaya kedua-dua kelas berubah serentak, atau tiada yang berubah.
     */
    public boolean swapTeachers(Class a, Class b) throws Exception {
        String sql = "UPDATE CLASS SET teacherID = CASE classID WHEN ? THEN ? ELSE ? END WHERE classID IN (?, ?)";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, a.getClassID());
            pstmt.setInt(2, b.getTeacherID());   // kelas A dapat guru kelas B
            pstmt.setInt(3, a.getTeacherID());   // kelas B dapat guru kelas A
            pstmt.setInt(4, a.getClassID());
            pstmt.setInt(5, b.getClassID());
            return pstmt.executeUpdate() == 2;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    // ================= MURID DALAM KELAS =================
    /**
     * Murid dalam satu kelas. Setiap baris: studentID, studentName, parentName, registerDate (boleh null).
     * Jika kolum STUDENT.registerDate belum ditambah, tarikh daftar dibiarkan kosong.
     */
    public List<Map<String, Object>> getStudentsByClass(int classID) throws Exception {
        try {
            return readStudents(classID, true);
        } catch (SQLException e) {
            // ORA-00904: kolum registerDate belum wujud. Baca tanpa tarikh daftar.
            return readStudents(classID, false);
        }
    }

    private List<Map<String, Object>> readStudents(int classID, boolean withDate) throws Exception {
        List<Map<String, Object>> list = new ArrayList<>();
        String sql = "SELECT s.studentID, s.studentName, p.parentName" + (withDate ? ", s.registerDate" : "") + " " +
                     "FROM STUDENT s LEFT JOIN PARENT p ON s.parentID = p.parentID " +
                     "WHERE s.classID = ? " +
                     "ORDER BY " + (withDate ? "s.registerDate ASC NULLS LAST, " : "") + "s.studentName ASC";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, classID);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new HashMap<>();
                    row.put("studentID", rs.getInt("studentID"));
                    row.put("studentName", rs.getString("studentName"));
                    row.put("parentName", rs.getString("parentName"));
                    row.put("registerDate", withDate ? rs.getDate("registerDate") : null);
                    list.add(row);
                }
            }
        }
        return list;
    }

    // ================= PENILAIAN MINGGU SEMASA =================
    /** Bilangan murid (berbeza) setiap kelas yang sudah dinilai antara tarikh from dan to. */
    public Map<Integer, Integer> getAssessedCountByClass(LocalDate from, LocalDate to) throws Exception {
        Map<Integer, Integer> map = new HashMap<>();
        String sql = "SELECT s.classID, COUNT(DISTINCT lp.studentID) AS cnt " +
                     "FROM LEARNINGPROGRESS lp JOIN STUDENT s ON lp.studentID = s.studentID " +
                     "WHERE lp.progressDate >= ? AND lp.progressDate < ? " +
                     "GROUP BY s.classID";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setDate(1, java.sql.Date.valueOf(from));
            pstmt.setDate(2, java.sql.Date.valueOf(to.plusDays(1)));
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    map.put(rs.getInt("classID"), rs.getInt("cnt"));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return map;
    }
}
