package dao;

import bean.Staff;
import util.DatabaseConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

public class StaffDAO {

    public boolean addStaff(Staff staff) throws Exception {
        String sql = "INSERT INTO STAFF (staffID, staffRole) VALUES (?, ?)";
        try (Connection conn = DatabaseConnection.getConnection()) {
            int newId = staff.getStaffID();
            if (newId <= 0) {
                String sqlNextId = "SELECT NVL(MAX(staffID), 0) + 1 AS nextId FROM STAFF";
                try (PreparedStatement psId = conn.prepareStatement(sqlNextId);
                     ResultSet rsId = psId.executeQuery()) {
                    if (rsId.next()) {
                        newId = rsId.getInt("nextId");
                        staff.setStaffID(newId);
                    }
                }
            }

            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setInt(1, newId);
                pstmt.setString(2, staff.getStaffRole());
                return pstmt.executeUpdate() > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public Staff getStaffById(int staffID) throws Exception {
        String sql = "SELECT staffID, staffRole FROM STAFF WHERE staffID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, staffID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    Staff staff = new Staff();
                    staff.setStaffID(rs.getInt("staffID"));
                    staff.setStaffRole(rs.getString("staffRole"));
                    return staff;
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return null;
    }

    public List<Staff> getAllStaff() throws Exception {
        List<Staff> list = new ArrayList<>();
        String sql = "SELECT staffID, staffRole FROM STAFF ORDER BY staffID ASC";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                Staff staff = new Staff();
                staff.setStaffID(rs.getInt("staffID"));
                staff.setStaffRole(rs.getString("staffRole"));
                list.add(staff);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    public boolean updateStaffRole(int staffID, String staffRole) throws Exception {
        String sql = "UPDATE STAFF SET staffRole = ? WHERE staffID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setString(1, staffRole);
            pstmt.setInt(2, staffID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }
}