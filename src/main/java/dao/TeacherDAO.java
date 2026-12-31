package dao;

import bean.Class;
import bean.Teacher;
import util.DatabaseConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class TeacherDAO {

    public boolean addTeacher(Teacher teacher) throws Exception {
        String sqlStaff = "INSERT INTO STAFF (staffID, staffRole) VALUES (?, 'Teacher')";
        String sqlTeacher = "INSERT INTO TEACHER (teacherID, teacherName, teacherEmail, teacherPassword, teacherPhoneNumber, adminID, " +
                            "teacherIC, teacherAddress, staffID) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)";

        try (Connection conn = DatabaseConnection.getConnection()) {
            conn.setAutoCommit(false);

            int newId = teacher.getTeacherID();
            if (newId <= 0) {
                String sqlNextId = "SELECT GREATEST(NVL((SELECT MAX(staffID) FROM STAFF), 0), NVL((SELECT MAX(teacherID) FROM TEACHER), 0)) + 1 AS nextId FROM DUAL";
                try (PreparedStatement psId = conn.prepareStatement(sqlNextId);
                     ResultSet rsId = psId.executeQuery()) {
                    if (rsId.next()) {
                        newId = rsId.getInt("nextId");
                        teacher.setTeacherID(newId);
                    }
                }
            }

            try (PreparedStatement psStaff = conn.prepareStatement(sqlStaff);
                 PreparedStatement pstmt = conn.prepareStatement(sqlTeacher)) {

                psStaff.setInt(1, newId);
                psStaff.executeUpdate();

                pstmt.setInt(1, newId);
                pstmt.setString(2, teacher.getTeacherName());
                pstmt.setString(3, teacher.getTeacherEmail());
                pstmt.setString(4, teacher.getTeacherPassword());
                pstmt.setString(5, teacher.getTeacherPhoneNumber());

                if (teacher.getAdminID() != null && teacher.getAdminID() > 0) {
                    pstmt.setInt(6, teacher.getAdminID());
                } else {
                    pstmt.setNull(6, Types.INTEGER);
                }
                pstmt.setString(7, teacher.getTeacherIC());
                pstmt.setString(8, teacher.getTeacherAddress());
                pstmt.setInt(9, newId);   // sama dengan staffID dalam STAFF

                int rows = pstmt.executeUpdate();
                conn.commit();
                return rows > 0;
            } catch (SQLException e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            System.err.println("Ralat addTeacher: " + e.getMessage());
            e.printStackTrace();
        }
        return false;
    }

    public Teacher getTeacherById(int teacherID) throws Exception {
        String sql = "SELECT teacherID, teacherName, teacherEmail, teacherPassword, teacherPhoneNumber, adminID, teacherIC, teacherAddress, staffID FROM TEACHER WHERE teacherID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, teacherID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    Teacher teacher = new Teacher();
                    teacher.setTeacherID(rs.getInt("teacherID"));
                    teacher.setTeacherName(rs.getString("teacherName"));
                    teacher.setTeacherEmail(rs.getString("teacherEmail"));
                    teacher.setTeacherPassword(rs.getString("teacherPassword"));
                    teacher.setTeacherPhoneNumber(rs.getString("teacherPhoneNumber"));
                    int adminID = rs.getInt("adminID");
                    teacher.setAdminID(rs.wasNull() ? null : adminID);
                    teacher.setTeacherIC(rs.getString("teacherIC"));
                    teacher.setTeacherAddress(rs.getString("teacherAddress"));
                    int staffID = rs.getInt("staffID");
                    teacher.setStaffID(rs.wasNull() ? null : staffID);
                    return teacher;
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return null;
    }

    public List<Teacher> getAllTeachers() throws Exception {
        List<Teacher> list = new ArrayList<>();
        String sql = "SELECT teacherID, teacherName, teacherEmail, teacherPassword, teacherPhoneNumber, adminID, teacherIC, teacherAddress, staffID FROM TEACHER ORDER BY teacherID ASC";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                Teacher teacher = new Teacher();
                teacher.setTeacherID(rs.getInt("teacherID"));
                teacher.setTeacherName(rs.getString("teacherName"));
                teacher.setTeacherEmail(rs.getString("teacherEmail"));
                teacher.setTeacherPassword(rs.getString("teacherPassword"));
                teacher.setTeacherPhoneNumber(rs.getString("teacherPhoneNumber"));
                int adminID = rs.getInt("adminID");
                teacher.setAdminID(rs.wasNull() ? null : adminID);
                teacher.setTeacherIC(rs.getString("teacherIC"));
                teacher.setTeacherAddress(rs.getString("teacherAddress"));
                int staffID = rs.getInt("staffID");
                teacher.setStaffID(rs.wasNull() ? null : staffID);
                list.add(teacher);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    /** Akaun admin juga disimpan dalam jadual TEACHER. Peraturan sama seperti LoginServlet. */
    public static boolean isAdminAccount(Teacher t) {
        String email = t.getTeacherEmail();
        return t.getTeacherID() == 101 || (email != null && email.trim().toLowerCase().startsWith("admin"));
    }

    /** Guru biasa sahaja, tanpa akaun admin. */
    public List<Teacher> getRegularTeachers() throws Exception {
        List<Teacher> list = new ArrayList<>();
        for (Teacher t : getAllTeachers()) {
            if (!isAdminAccount(t)) list.add(t);
        }
        return list;
    }

    public boolean updateTeacher(Teacher teacher) throws Exception {
        String sql = "UPDATE TEACHER SET teacherName = ?, teacherEmail = ?, teacherPassword = ?, " +
                     "teacherPhoneNumber = ?, adminID = ?, teacherIC = ?, teacherAddress = ? WHERE teacherID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setString(1, teacher.getTeacherName());
            pstmt.setString(2, teacher.getTeacherEmail());
            pstmt.setString(3, teacher.getTeacherPassword());
            pstmt.setString(4, teacher.getTeacherPhoneNumber());

            if (teacher.getAdminID() != null && teacher.getAdminID() > 0) {
                pstmt.setInt(5, teacher.getAdminID());
            } else {
                pstmt.setNull(5, Types.INTEGER);
            }
            pstmt.setString(6, teacher.getTeacherIC());
            pstmt.setString(7, teacher.getTeacherAddress());
            pstmt.setInt(8, teacher.getTeacherID());

            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean resetTeacherPassword(int teacherID, String newPassword) throws Exception {
        String sql = "UPDATE TEACHER SET teacherPassword = ? WHERE teacherID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, newPassword);
            pstmt.setInt(2, teacherID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    /** Benar jika IC ini sudah digunakan oleh guru lain. Sengkang dan jarak diabaikan. */
    public boolean isIcTaken(String teacherIC, int exceptTeacherID) throws Exception {
        if (teacherIC == null || teacherIC.isBlank()) return false;
        String sql = "SELECT COUNT(*) FROM TEACHER WHERE REPLACE(REPLACE(teacherIC, '-', ''), ' ', '') = ? AND teacherID <> ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, teacherIC.replaceAll("[- ]", ""));
            ps.setInt(2, exceptTeacherID);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        }
    }

    /**
     * Sebab guru tidak boleh dipadam: "hasClass" (masih guru kelas), "hasRecords" (ada rekod
     * perkembangan, berita atau mesej), atau null jika boleh dipadam.
     */
    public String getDeleteBlocker(int teacherID) throws Exception {
        String sql = "SELECT (SELECT COUNT(*) FROM CLASS WHERE teacherID = ?) AS classCount, " +
                     "(SELECT COUNT(*) FROM LEARNINGPROGRESS WHERE teacherID = ?) + " +
                     "(SELECT COUNT(*) FROM NEWS WHERE teacherID = ?) + " +
                     "(SELECT COUNT(*) FROM CHAT WHERE teacherID = ?) AS recordCount FROM DUAL";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            for (int i = 1; i <= 4; i++) {
                ps.setInt(i, teacherID);
            }
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    if (rs.getInt("classCount") > 0) return "hasClass";
                    if (rs.getInt("recordCount") > 0) return "hasRecords";
                }
            }
        }
        return null;
    }

    /** Semak getDeleteBlocker dahulu sebelum memanggil kaedah ini. */
    public boolean deleteTeacher(int teacherID) throws Exception {
        String sqlTeacher = "DELETE FROM TEACHER WHERE teacherID = ?";
        String sqlStaff = "DELETE FROM STAFF WHERE staffID = ?";

        try (Connection conn = DatabaseConnection.getConnection()) {
            conn.setAutoCommit(false);
            try (PreparedStatement psTeacher = conn.prepareStatement(sqlTeacher);
                 PreparedStatement psStaff = conn.prepareStatement(sqlStaff)) {

                psTeacher.setInt(1, teacherID);
                int rows = psTeacher.executeUpdate();

                psStaff.setInt(1, teacherID);
                psStaff.executeUpdate();

                conn.commit();
                return rows > 0;
            } catch (SQLException e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public List<bean.Class> getAllClasses() {
        List<bean.Class> classList = new ArrayList<>();
        String sql = "SELECT CLASSID, CLASSNAME, ACADEMICYEAR, TEACHERID FROM CLASS ORDER BY CLASSNAME ASC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                bean.Class c = new bean.Class();
                c.setClassID(rs.getInt("CLASSID"));
                c.setClassName(rs.getString("CLASSNAME"));
                c.setAcademicYear(rs.getInt("ACADEMICYEAR"));
                c.setTeacherID(rs.getInt("TEACHERID"));
                classList.add(c);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return classList;
    }

    public int getStudentCountByClass(int classID) {
        String sql = "SELECT COUNT(*) FROM STUDENT WHERE CLASSID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, classID);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt(1);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return 0;
    }

    /** Bilangan guru biasa (tanpa admin) untuk Papan Pemuka. */
    public int getTeacherCount() {
        try {
            return getRegularTeachers().size();
        } catch (Exception e) {
            e.printStackTrace();
        }
        return 0;
    }
}