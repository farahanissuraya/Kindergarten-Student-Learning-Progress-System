package dao;

import bean.Admin;
import util.DatabaseConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

public class AdminDAO {

    public boolean addAdmin(Admin admin) throws Exception {
        String sqlStaff = "INSERT INTO STAFF (staffID, staffRole) VALUES (?, 'Admin')";
        String sqlAdmin = "INSERT INTO ADMIN (adminID, staffID) VALUES (?, ?)";

        try (Connection conn = DatabaseConnection.getConnection()) {
            conn.setAutoCommit(false);

            int staffId = admin.getStaffID();
            if (staffId <= 0) {
                String sqlNextStaffId = "SELECT NVL(MAX(staffID), 0) + 1 AS nextId FROM STAFF";
                try (PreparedStatement psId = conn.prepareStatement(sqlNextStaffId);
                     ResultSet rsId = psId.executeQuery()) {
                    if (rsId.next()) {
                        staffId = rsId.getInt("nextId");
                        admin.setStaffID(staffId);
                    }
                }
            }

            int adminId = admin.getAdminID() > 0 ? admin.getAdminID() : staffId;
            admin.setAdminID(adminId);

            try (PreparedStatement psStaff = conn.prepareStatement(sqlStaff);
                 PreparedStatement psAdmin = conn.prepareStatement(sqlAdmin)) {

                psStaff.setInt(1, staffId);
                psStaff.executeUpdate();

                psAdmin.setInt(1, adminId);
                psAdmin.setInt(2, staffId);
                int rows = psAdmin.executeUpdate();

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

    public Admin getAdminById(int adminID) throws Exception {
        String sql = "SELECT a.adminID, a.staffID, s.staffRole " +
                     "FROM ADMIN a " +
                     "JOIN STAFF s ON a.staffID = s.staffID " +
                     "WHERE a.adminID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            pstmt.setInt(1, adminID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    Admin admin = new Admin();
                    admin.setAdminID(rs.getInt("adminID"));
                    admin.setStaffID(rs.getInt("staffID"));
                    admin.setStaffRole(rs.getString("staffRole"));
                    return admin;
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return null;
    }

    public List<Admin> getAllAdmins() throws Exception {
        List<Admin> list = new ArrayList<>();
        String sql = "SELECT a.adminID, a.staffID, s.staffRole " +
                     "FROM ADMIN a " +
                     "JOIN STAFF s ON a.staffID = s.staffID " +
                     "ORDER BY a.adminID ASC";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                Admin admin = new Admin();
                admin.setAdminID(rs.getInt("adminID"));
                admin.setStaffID(rs.getInt("staffID"));
                admin.setStaffRole(rs.getString("staffRole"));
                list.add(admin);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }
}