import bean.News;
import dao.NewsDAO;

import util.Lang;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;
import java.io.File;
import java.io.IOException;
import java.nio.file.Paths;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;

@WebServlet("/NewsServlet")
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024,      // 1MB
    maxFileSize = 2 * 1024 * 1024,        // 2MB setiap fail
    maxRequestSize = 12 * 1024 * 1024     // 12MB keseluruhan
)
public class NewsServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final int MAX_ATTACHMENTS = 5;
    private static final long MAX_FILE_BYTES = 2L * 1024 * 1024;
    private NewsDAO newsDAO;

    @Override
    public void init() {
        newsDAO = new NewsDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try {
            List<News> newsList = newsDAO.getAllNews();
            request.setAttribute("newsList", newsList);
            request.setAttribute("activeTab", "news");
            request.getRequestDispatcher("news.jsp").forward(request, response);
        } catch (Exception e) {
            e.printStackTrace();
            response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, Lang.t(request, "Could not load the bulletins.", "Ralat memuatkan data buletin."));
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        String userRole = "Teacher";
        Integer loggedInTeacherID = null;

        if (session != null) {
            Object roleObj = session.getAttribute("userRole") != null
                    ? session.getAttribute("userRole")
                    : session.getAttribute("role");
            if (roleObj != null && !roleObj.toString().isBlank()) {
                userRole = roleObj.toString().trim();
            }

            Object tidObj = session.getAttribute("teacherID") != null
                    ? session.getAttribute("teacherID")
                    : session.getAttribute("teacherId");
            if (tidObj != null) {
                try {
                    loggedInTeacherID = Integer.parseInt(tidObj.toString().trim());
                } catch (Exception ignored) {}
            }
        }

        if (loggedInTeacherID == null || loggedInTeacherID == 0) {
            loggedInTeacherID = newsDAO.getValidTeacherID();
        }

        String action = request.getParameter("action");
        boolean isStaff = "Teacher".equalsIgnoreCase(userRole) || "Admin".equalsIgnoreCase(userRole);

        try {
            if ("add".equals(action) && isStaff) {
                List<String> uploadedPaths = handleUploadedAttachments(request, 0);

                News news = new News();
                news.setNewsID(getNextNewsId());
                news.setNewsTitle(request.getParameter("title"));
                news.setNewsCategory(request.getParameter("category"));
                news.setTargetAudience(request.getParameter("targetAudience"));
                news.setNewsContent(request.getParameter("content"));
                news.setTeacherID(loggedInTeacherID);
                news.setNewsDate(new Timestamp(System.currentTimeMillis()));
                news.setPinned(request.getParameter("pinned") != null);
                news.setNewsAttachment(uploadedPaths.isEmpty() ? null : String.join(",", uploadedPaths));

                newsDAO.addNews(news);

            } else if ("update".equals(action) && isStaff) {
                int newsID = Integer.parseInt(request.getParameter("newsID"));

                List<String> finalPaths = new ArrayList<>();
                String existingRaw = request.getParameter("existingAttachments");
                if (existingRaw != null && !existingRaw.trim().isEmpty()) {
                    for (String path : existingRaw.split(",")) {
                        String trimmed = path.trim();
                        if (!trimmed.isEmpty() && finalPaths.size() < MAX_ATTACHMENTS) {
                            finalPaths.add(trimmed);
                        }
                    }
                }

                List<String> newlyUploaded = handleUploadedAttachments(request, finalPaths.size());
                finalPaths.addAll(newlyUploaded);

                News news = new News();
                news.setNewsID(newsID);
                news.setNewsTitle(request.getParameter("title"));
                news.setNewsCategory(request.getParameter("category"));
                news.setTargetAudience(request.getParameter("targetAudience"));
                news.setNewsContent(request.getParameter("content"));
                news.setTeacherID(loggedInTeacherID);
                news.setPinned(request.getParameter("pinned") != null);
                news.setNewsAttachment(finalPaths.isEmpty() ? null : String.join(",", finalPaths));

                newsDAO.updateNews(news);

            } else if ("delete".equals(action) && "Admin".equalsIgnoreCase(userRole)) {
                int newsID = Integer.parseInt(request.getParameter("newsID"));
                newsDAO.deleteNews(newsID);
            }

            response.sendRedirect("NewsServlet");

        } catch (IllegalStateException sizeEx) {
            sizeEx.printStackTrace();
            response.sendRedirect("NewsServlet?error=filesize");
        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect("NewsServlet?error=true");
        }
    }

    private List<String> handleUploadedAttachments(HttpServletRequest request, int existingCount)
            throws IOException, ServletException {
        List<String> savedPaths = new ArrayList<>();
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase().startsWith("multipart/")) {
            return savedPaths;
        }

        String appRoot = getServletContext().getRealPath("");
        if (appRoot == null) {
            appRoot = System.getProperty("java.io.tmpdir");
        }
        String uploadDirPath = appRoot + File.separator + "uploads" + File.separator + "news";
        File uploadDir = new File(uploadDirPath);
        if (!uploadDir.exists()) {
            uploadDir.mkdirs();
        }

        int currentCount = existingCount;
        for (Part part : request.getParts()) {
            if ("newsAttachment".equals(part.getName()) && part.getSize() > 0) {
                if (currentCount >= MAX_ATTACHMENTS) break;
                if (part.getSize() > MAX_FILE_BYTES) continue;

                String submitted = part.getSubmittedFileName();
                if (submitted == null || submitted.trim().isEmpty()) continue;

                String cleanOriginal = Paths.get(submitted).getFileName().toString()
                        .replaceAll("[^a-zA-Z0-9._-]", "_");
                String uniqueName = System.currentTimeMillis() + "_" + currentCount + "_" + cleanOriginal;
                part.write(uploadDirPath + File.separator + uniqueName);
                savedPaths.add("uploads/news/" + uniqueName);
                currentCount++;
            }
        }
        return savedPaths;
    }

    private int getNextNewsId() {
        try {
            List<News> all = newsDAO.getAllNews();
            if (all.isEmpty()) return 1;
            int max = 0;
            for (News n : all) {
                if (n.getNewsID() > max) max = n.getNewsID();
            }
            return max + 1;
        } catch (Exception e) {
            return (int) (System.currentTimeMillis() % 10000);
        }
    }
}