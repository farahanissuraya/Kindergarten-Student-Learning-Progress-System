package dao;

import bean.Parent;
import util.DatabaseConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class ParentDAO {

    public boolean addParent(Parent parent) throws Exception {
    	String sql = "INSERT INTO Parent (parentID, parentName, parentEmail, parentPassword, parentPhoneNumber, parentIC, parentGender, parentAddress) VALUES (?, ?, ?, ?, ?, ?, ?, ?)";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, parent.getParentID());
            pstmt.setString(2, parent.getParentName());
            pstmt.setString(3, parent.getParentEmail());
            pstmt.setString(4, parent.getParentPassword());
            pstmt.setString(5, parent.getParentPhoneNumber());
            pstmt.setString(6, parent.getParentIC());
            pstmt.setString(7, parent.getParentGender());
            pstmt.setString(8, parent.getParentAddress());
            
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public Parent getParentById(int parentID) throws Exception {
        String sql = "SELECT * FROM Parent WHERE parentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, parentID);
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                Parent parent = new Parent();
                parent.setParentID(rs.getInt("parentID"));
                parent.setParentName(rs.getString("parentName"));
                parent.setParentEmail(rs.getString("parentEmail"));
                parent.setParentPassword(rs.getString("parentPassword"));
                parent.setParentPhoneNumber(rs.getString("parentPhoneNumber"));
                parent.setParentIC(rs.getString("parentIC"));
                parent.setParentGender(rs.getString("parentGender"));
                parent.setParentAddress(rs.getString("parentAddress"));
                return parent;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return null;
    }

    public List<Parent> getAllParents() throws Exception {
        List<Parent> list = new ArrayList<>();
        String sql = "SELECT * FROM Parent";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            
            while (rs.next()) {
                Parent parent = new Parent();
                parent.setParentID(rs.getInt("parentID"));
                parent.setParentName(rs.getString("parentName"));
                parent.setParentEmail(rs.getString("parentEmail"));
                parent.setParentPassword(rs.getString("parentPassword"));
                parent.setParentPhoneNumber(rs.getString("parentPhoneNumber"));
                list.add(parent);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    /** Benar jika emel ini sudah digunakan oleh penjaga lain. */
    public boolean isEmailTaken(String email, int exceptParentID) throws Exception {
        String sql = "SELECT COUNT(*) FROM Parent WHERE LOWER(TRIM(parentEmail)) = LOWER(?) AND parentID <> ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, email);
            ps.setInt(2, exceptParentID);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        }
    }

    public boolean updateParent(Parent parent) throws Exception {
        String sql = "UPDATE Parent SET parentName = ?, parentEmail = ?, parentPassword = ?, parentPhoneNumber = ? WHERE parentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setString(1, parent.getParentName());
            pstmt.setString(2, parent.getParentEmail());
            pstmt.setString(3, parent.getParentPassword());
            pstmt.setString(4, parent.getParentPhoneNumber());
            pstmt.setInt(5, parent.getParentID());
            
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean deleteParent(int parentID) throws Exception {
        String sql = "DELETE FROM Parent WHERE parentID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, parentID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public int getParentCount() {
        String sql = "SELECT COUNT(*) FROM Parent";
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

    // ==========================================
    // KOD TAMBAHAN UNTUK STUDENT DIRECTORY
    // ==========================================
    public Map<Integer, Parent> getAllParentsMap() throws Exception {
        Map<Integer, Parent> parentMap = new HashMap<>();
        String sql = "SELECT * FROM Parent";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            
            while (rs.next()) {
                Parent parent = new Parent();
                parent.setParentID(rs.getInt("parentID"));
                parent.setParentName(rs.getString("parentName"));
                parent.setParentEmail(rs.getString("parentEmail"));
                parent.setParentPassword(rs.getString("parentPassword"));
                parent.setParentPhoneNumber(rs.getString("parentPhoneNumber"));
                
                parentMap.put(parent.getParentID(), parent);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return parentMap;
    }
}