package dao;

import bean.Student;
import util.DatabaseConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class StudentDAO {

    private Student mapRowToStudent(ResultSet rs) throws SQLException {
        Student student = new Student();
        student.setStudentID(rs.getInt("studentID"));
        student.setStudentName(rs.getString("studentName"));

        int age = rs.getInt("studentAge");
        student.setStudentAge(rs.wasNull() ? null : age);

        int classIdVal = rs.getInt("classID");
        student.setClassID(rs.wasNull() ? 0 : classIdVal);

        student.setParentID(rs.getInt("parentID"));
        student.setStudentIC(rs.getString("studentIC"));
        student.setStudentGender(rs.getString("studentGender"));
        return student;
    }

    public boolean addStudent(Student student) throws Exception {
        String sql = "INSERT INTO STUDENT (studentID, studentName, studentAge, classID, parentID, studentIC, studentGender) VALUES (?, ?, ?, ?, ?, ?, ?)";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, student.getStudentID());
            pstmt.setString(2, student.getStudentName());
            if (student.getStudentAge() != null) {
                pstmt.setInt(3, student.getStudentAge());
            } else {
                pstmt.setNull(3, Types.INTEGER);
            }
            if (student.getClassID() > 0) {
                pstmt.setInt(4, student.getClassID());
            } else {
                pstmt.setNull(4, Types.INTEGER);
            }
            pstmt.setInt(5, student.getParentID());
            pstmt.setString(6, student.getStudentIC());
            pstmt.setString(7, student.getStudentGender());

            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public Student getStudentById(int studentID) throws Exception {
        String sql = "SELECT s.*, c.className " +
                     "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                     "WHERE s.studentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, studentID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    return mapRowToStudent(rs);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return null;
    }

    public List<Student> getAllStudents() throws Exception {
        List<Student> list = new ArrayList<>();
        String sql = "SELECT s.*, c.className " +
                     "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                     "ORDER BY s.studentID ASC";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                list.add(mapRowToStudent(rs));
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    public boolean updateStudent(Student student) throws Exception {
        String sql = "UPDATE STUDENT SET studentName = ?, studentAge = ?, classID = ?, parentID = ?, studentIC = ?, studentGender = ? WHERE studentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setString(1, student.getStudentName());
            if (student.getStudentAge() != null) {
                pstmt.setInt(2, student.getStudentAge());
            } else {
                pstmt.setNull(2, Types.INTEGER);
            }
            if (student.getClassID() > 0) {
                pstmt.setInt(3, student.getClassID());
            } else {
                pstmt.setNull(3, Types.INTEGER);
            }
            pstmt.setInt(4, student.getParentID());
            pstmt.setString(5, student.getStudentIC());
            pstmt.setString(6, student.getStudentGender());
            pstmt.setInt(7, student.getStudentID());

            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    /**
     * Kemas kini murid dan penjaganya serentak: dua-dua disimpan, atau tiada langsung.
     * Kata laluan penjaga tidak disentuh.
     */
    public void updateStudentAndParent(Student student, bean.Parent parent) throws Exception {
        String sqlStudent = "UPDATE STUDENT SET studentName = ?, studentAge = ?, classID = ?, studentIC = ?, studentGender = ? WHERE studentID = ?";
        String sqlParent = "UPDATE PARENT SET parentName = ?, parentEmail = ?, parentPhoneNumber = ?, parentAddress = ? WHERE parentID = ?";
        try (Connection conn = DatabaseConnection.getConnection()) {
            conn.setAutoCommit(false);
            try (PreparedStatement ps = conn.prepareStatement(sqlStudent);
                 PreparedStatement pp = conn.prepareStatement(sqlParent)) {
                ps.setString(1, student.getStudentName());
                ps.setInt(2, student.getStudentAge());
                ps.setInt(3, student.getClassID());
                ps.setString(4, student.getStudentIC());
                ps.setString(5, student.getStudentGender());
                ps.setInt(6, student.getStudentID());
                ps.executeUpdate();

                pp.setString(1, parent.getParentName());
                pp.setString(2, parent.getParentEmail());
                pp.setString(3, parent.getParentPhoneNumber());
                pp.setString(4, parent.getParentAddress());
                pp.setInt(5, parent.getParentID());
                pp.executeUpdate();

                conn.commit();
            } catch (SQLException e) {
                conn.rollback();
                throw e;
            }
        }
    }

    public boolean deleteStudent(int studentID) throws Exception {
        String sql = "DELETE FROM STUDENT WHERE studentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, studentID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public int getStudentCount() {
        String sql = "SELECT COUNT(*) FROM STUDENT";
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

    public List<Student> getStudentsByParentID(int parentID) throws Exception {
        List<Student> list = new ArrayList<>();
        String sql = "SELECT s.*, c.className " +
                     "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                     "WHERE s.parentID = ? ORDER BY s.studentID ASC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, parentID);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRowToStudent(rs));
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }
}