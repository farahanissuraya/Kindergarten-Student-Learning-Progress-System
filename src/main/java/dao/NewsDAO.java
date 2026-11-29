package dao;

import bean.News;
import util.DatabaseConnection;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class NewsDAO {

    public boolean addNews(News news) throws Exception {
        String sql = "INSERT INTO News (newsID, newsTitle, newsContent, newsDate, newsCategory, teacherID, targetAudience, pinned, newsAttachment) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)";
        
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, news.getNewsID());
            pstmt.setString(2, news.getNewsTitle());
            pstmt.setString(3, news.getNewsContent());
            pstmt.setTimestamp(4, news.getNewsDate());
            pstmt.setString(5, news.getNewsCategory());
            pstmt.setInt(6, news.getTeacherID());
            pstmt.setString(7, news.getTargetAudience());
            pstmt.setInt(8, news.isPinned() ? 1 : 0);
            pstmt.setString(9, news.getNewsAttachment());
            
            return pstmt.executeUpdate() > 0;
            
        } catch (SQLException e) {
            System.out.println("Ralat SQL semasa tambah berita: " + e.getMessage());
            e.printStackTrace(); 
        }
        return false;
    }

    public List<News> getAllNews() throws Exception {
        List<News> list = new ArrayList<>();
        String sql = "SELECT * FROM News ORDER BY pinned DESC, newsDate DESC";
        
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            
            while (rs.next()) {
                News news = new News();
                news.setNewsID(rs.getInt("newsID"));
                news.setNewsTitle(rs.getString("newsTitle"));
                news.setNewsContent(rs.getString("newsContent"));
                news.setNewsDate(rs.getTimestamp("newsDate"));
                news.setNewsCategory(rs.getString("newsCategory"));
                news.setTeacherID(rs.getInt("teacherID"));
                news.setTargetAudience(rs.getString("targetAudience"));
                news.setPinned(rs.getInt("pinned") == 1);
                news.setNewsAttachment(rs.getString("newsAttachment"));
                list.add(news);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return list;
    }

    public News getNewsById(int newsID) {
        String sql = "SELECT * FROM News WHERE newsID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, newsID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    News news = new News();
                    news.setNewsID(rs.getInt("newsID"));
                    news.setNewsTitle(rs.getString("newsTitle"));
                    news.setNewsContent(rs.getString("newsContent"));
                    news.setNewsDate(rs.getTimestamp("newsDate"));
                    news.setNewsCategory(rs.getString("newsCategory"));
                    news.setTeacherID(rs.getInt("teacherID"));
                    news.setTargetAudience(rs.getString("targetAudience"));
                    news.setPinned(rs.getInt("pinned") == 1);
                    news.setNewsAttachment(rs.getString("newsAttachment"));
                    return news;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    public String getTeacherNameById(int teacherID) {
        String sql = "SELECT teacherName FROM Teacher WHERE teacherID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, teacherID);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    return rs.getString("teacherName");
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return "Teacher #" + teacherID;
    }

    public boolean updateNews(News news) throws Exception {
        String sql = "UPDATE News SET newsTitle = ?, newsContent = ?, newsCategory = ?, teacherID = ?, targetAudience = ?, pinned = ?, newsAttachment = ? WHERE newsID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setString(1, news.getNewsTitle());
            pstmt.setString(2, news.getNewsContent());
            pstmt.setString(3, news.getNewsCategory());
            pstmt.setInt(4, news.getTeacherID());
            pstmt.setString(5, news.getTargetAudience());
            pstmt.setInt(6, news.isPinned() ? 1 : 0);
            pstmt.setString(7, news.getNewsAttachment());
            pstmt.setInt(8, news.getNewsID());
            
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean deleteNews(int newsID) throws Exception {
        String sql = "DELETE FROM News WHERE newsID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            
            pstmt.setInt(1, newsID);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public int getNewsCount() {
        String sql = "SELECT COUNT(*) FROM News";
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
    
    public int getValidTeacherID() {
        String sql = "SELECT teacherID FROM Teacher FETCH FIRST 1 ROWS ONLY";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            if (rs.next()) {
                return rs.getInt("teacherID");
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return 1;
    }
    
    public List<News> getNewsForParents() {
        List<News> list = new ArrayList<>();
        String sql = "SELECT NEWSID, TEACHERID, NEWSTITLE, NEWSCONTENT, NEWSCATEGORY, " +
                     "TARGETAUDIENCE, PINNED, NEWSATTACHMENT, NEWSDATE " +
                     "FROM NEWS " +
                     "WHERE UPPER(NVL(TARGETAUDIENCE, 'ALL')) IN ('ALL', 'PARENTS') " +
                     "ORDER BY PINNED DESC, NEWSDATE DESC, NEWSID DESC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                News n = new News();
                n.setNewsID(rs.getInt("NEWSID"));
                n.setTeacherID(rs.getInt("TEACHERID"));
                n.setNewsTitle(rs.getString("NEWSTITLE"));
                n.setNewsContent(rs.getString("NEWSCONTENT"));
                n.setNewsCategory(rs.getString("NEWSCATEGORY"));
                n.setTargetAudience(rs.getString("TARGETAUDIENCE"));
                n.setPinned(rs.getInt("PINNED") == 1);
                n.setNewsAttachment(rs.getString("NEWSATTACHMENT"));
                n.setNewsDate(rs.getTimestamp("NEWSDATE"));
                list.add(n);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }
    
}