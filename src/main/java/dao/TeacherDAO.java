package dao;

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
        String sqlTeacher = "INSERT INTO TEACHER (teacherID, teacherName, teacherEmail, teacherPassword, teacherPhoneNumber, teacherIC, teacherAddress, adminID) " +
                            "VALUES (?, ?, ?, ?, ?, ?, ?, ?)";

        try (Connection conn = DatabaseConnection.getConnection()) {
            conn.setAutoCommit(false);

            // Jika teacherID belum ditetapkan, jana ID baharu berdasarkan STAFF / TEACHER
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

                // 1. Masukkan ke jadual induk STAFF dahulu
                psStaff.setInt(1, newId);
                psStaff.executeUpdate();

                // 2. Masukkan ke jadual TEACHER
                pstmt.setInt(1, newId);
                pstmt.setString(2, teacher.getTeacherName());
                pstmt.setString(3, teacher.getTeacherEmail());
                pstmt.setString(4, teacher.getTeacherPassword());
                pstmt.setString(5, teacher.getTeacherPhoneNumber());
                pstmt.setString(6, teacher.getTeacherIC());
                pstmt.setString(7, teacher.getTeacherAddress());

                if (teacher.getAdminID() != null && teacher.getAdminID() > 0) {
                    pstmt.setInt(8, teacher.getAdminID());
                } else {
                    pstmt.setNull(8, Types.INTEGER);
                }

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
        String sql = "SELECT * FROM TEACHER WHERE teacherID = ?";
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
                    teacher.setTeacherIC(rs.getString("teacherIC"));
                    teacher.setTeacherAddress(rs.getString("teacherAddress"));
                    int adminID = rs.getInt("adminID");
                    teacher.setAdminID(rs.wasNull() ? null : adminID);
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
        String sql = "SELECT * FROM TEACHER ORDER BY teacherID ASC";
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
                teacher.setTeacherIC(rs.getString("teacherIC"));
                teacher.setTeacherAddress(rs.getString("teacherAddress"));
                int adminID = rs.getInt("adminID");
                teacher.setAdminID(rs.wasNull() ? null : adminID);
                list.add(teacher);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    public boolean updateTeacher(Teacher teacher) throws Exception {
        String sql = "UPDATE TEACHER SET teacherName = ?, teacherEmail = ?, teacherPassword = ?, " +
                     "teacherPhoneNumber = ?, teacherIC = ?, teacherAddress = ?, adminID = ? " +
                     "WHERE teacherID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setString(1, teacher.getTeacherName());
            pstmt.setString(2, teacher.getTeacherEmail());
            pstmt.setString(3, teacher.getTeacherPassword());
            pstmt.setString(4, teacher.getTeacherPhoneNumber());
            pstmt.setString(5, teacher.getTeacherIC());
            pstmt.setString(6, teacher.getTeacherAddress());

            if (teacher.getAdminID() != null && teacher.getAdminID() > 0) {
                pstmt.setInt(7, teacher.getAdminID());
            } else {
                pstmt.setNull(7, Types.INTEGER);
            }
            pstmt.setInt(8, teacher.getTeacherID());

            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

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

    public int getTeacherCount() {
        String sql = "SELECT COUNT(*) FROM TEACHER";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            if (rs.next()) {
                return rs.getInt(1);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return 0;
    }
}