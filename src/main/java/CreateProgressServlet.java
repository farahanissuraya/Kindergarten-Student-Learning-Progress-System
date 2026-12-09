import bean.LearningProgress;
import bean.Student;
import dao.LearningProgressDAO;
import dao.StudentDAO;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.util.List;

@WebServlet("/createProgress")
public class CreateProgressServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        try {
            StudentDAO studentDAO = new StudentDAO();
            List<Student> students = studentDAO.getAllStudents();
            request.setAttribute("students", students);

            String studentIdParam = request.getParameter("studentId");
            if (studentIdParam != null && !studentIdParam.isEmpty()) {
                request.setAttribute("targetStudentId", Integer.parseInt(studentIdParam));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        request.getRequestDispatcher("createProgress.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        String submissionMode = request.getParameter("submissionMode");
        if ("batch".equalsIgnoreCase(submissionMode)) {
            handleBatchSubmission(request, response);
            return;
        }

        try {
            LearningProgressDAO dao = new LearningProgressDAO();
            int studentID = Integer.parseInt(request.getParameter("studentID"));
            String rawDate = request.getParameter("progressDate"); // Format HTML: yyyy-MM-dd
            String progressDate = formatToOracleDate(rawDate);      // Ditukar kepada: dd-MM-yyyy
            String homeRecommendation = request.getParameter("homeRecommendation");
            String editProgressIDStr = request.getParameter("editProgressID");
            String editReportDate = request.getParameter("editReportDate");

            int teacherID = resolveTeacherID(request);

            // Ambil input ketiga-tiga domain (1 rekod lengkap = Reading + Writing + Counting)
            String readingTopic = request.getParameter("readingTopic");
            int readingRating = parseScale(request.getParameter("readingRating"));
            String readingComment = request.getParameter("readingComment");

            String writingTopic = request.getParameter("writingTopic");
            int writingRating = parseScale(request.getParameter("writingRating"));
            String writingComment = request.getParameter("writingComment");

            String countingTopic = request.getParameter("countingTopic");
            int countingRating = parseScale(request.getParameter("countingRating"));
            String countingComment = request.getParameter("countingComment");

            LearningProgress lp = buildLearningProgress(
                    studentID, teacherID, progressDate,
                    readingTopic, readingRating, readingComment,
                    writingTopic, writingRating, writingComment,
                    countingTopic, countingRating, countingComment,
                    homeRecommendation
            );

            // Tentukan sama ada UPDATE atau INSERT
            int targetProgressID = 0;
            if (editProgressIDStr != null && !editProgressIDStr.isEmpty()) {
                try {
                    targetProgressID = Integer.parseInt(editProgressIDStr);
                } catch (NumberFormatException ignored) {}
            }

            if (targetProgressID <= 0 && editReportDate != null && !editReportDate.trim().isEmpty()) {
                List<LearningProgress> existingList = dao.getRecordsByStudentAndDate(studentID, formatToOracleDate(editReportDate.trim()));
                if (!existingList.isEmpty()) {
                    targetProgressID = existingList.get(0).getProgressID();
                }
            }

            if (targetProgressID > 0) {
                lp.setProgressID(targetProgressID);
                dao.updateLearningProgress(lp);
            } else {
                dao.addLearningProgress(lp);
            }

            response.sendRedirect(request.getContextPath() + "/ProgressServlet?studentId=" + studentID);
            return;

        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Ralat simpan rekod: " + e.getMessage());
        }

        doGet(request, response);
    }

    private void handleBatchSubmission(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        try {
            LearningProgressDAO dao = new LearningProgressDAO();
            int teacherID = resolveTeacherID(request);

            String rawDate = request.getParameter("batchProgressDate");
            String progressDate = formatToOracleDate(rawDate);

            String readingTopic = request.getParameter("batchReadingTopic");
            String writingTopic = request.getParameter("batchWritingTopic");
            String countingTopic = request.getParameter("batchCountingTopic");

            int firstRedirectStudentId = -1;

            // 1. Simpan semua murid dalam senarai INCLUDE (Penilaian Seragam)
            String includedIdsRaw = request.getParameter("includedStudentIDs");
            if (includedIdsRaw != null && !includedIdsRaw.trim().isEmpty()) {
                int incReadRating = parseScale(request.getParameter("incReadingRating"));
                String incReadComment = request.getParameter("incReadingComment");

                int incWriteRating = parseScale(request.getParameter("incWritingRating"));
                String incWriteComment = request.getParameter("incWritingComment");

                int incCountRating = parseScale(request.getParameter("incCountingRating"));
                String incCountComment = request.getParameter("incCountingComment");

                String incHomeRec = request.getParameter("incHomeRecommendation");

                for (String sidStr : includedIdsRaw.split(",")) {
                    String trimmed = sidStr.trim();
                    if (trimmed.isEmpty()) continue;
                    int sid = Integer.parseInt(trimmed);
                    if (firstRedirectStudentId == -1) firstRedirectStudentId = sid;

                    LearningProgress lp = buildLearningProgress(
                            sid, teacherID, progressDate,
                            readingTopic, incReadRating, incReadComment,
                            writingTopic, incWriteRating, incWriteComment,
                            countingTopic, incCountRating, incCountComment,
                            incHomeRec
                    );
                    dao.addLearningProgress(lp);
                }
            }

            // 2. Simpan semua murid dalam setiap Section EXCLUDE
            int secCount = 0;
            String secCountStr = request.getParameter("excludedSectionCount");
            if (secCountStr != null && !secCountStr.trim().isEmpty()) {
                try {
                    secCount = Integer.parseInt(secCountStr.trim());
                } catch (NumberFormatException ignored) {}
            }

            for (int i = 0; i < secCount; i++) {
                String secIdsRaw = request.getParameter("secStudentIDs_" + i);
                if (secIdsRaw == null || secIdsRaw.trim().isEmpty()) continue;

                int secReadRating = parseScale(request.getParameter("secReadingRating_" + i));
                String secReadComment = request.getParameter("secReadingComment_" + i);

                int secWriteRating = parseScale(request.getParameter("secWritingRating_" + i));
                String secWriteComment = request.getParameter("secWritingComment_" + i);

                int secCountRating = parseScale(request.getParameter("secCountingRating_" + i));
                String secCountComment = request.getParameter("secCountingComment_" + i);

                String secHomeRec = request.getParameter("secHomeRecommendation_" + i);

                for (String sidStr : secIdsRaw.split(",")) {
                    String trimmed = sidStr.trim();
                    if (trimmed.isEmpty()) continue;
                    int sid = Integer.parseInt(trimmed);
                    if (firstRedirectStudentId == -1) firstRedirectStudentId = sid;

                    LearningProgress lp = buildLearningProgress(
                            sid, teacherID, progressDate,
                            readingTopic, secReadRating, secReadComment,
                            writingTopic, secWriteRating, secWriteComment,
                            countingTopic, secCountRating, secCountComment,
                            secHomeRec
                    );
                    dao.addLearningProgress(lp);
                }
            }

            if (firstRedirectStudentId > 0) {
                response.sendRedirect(request.getContextPath() + "/ProgressServlet?studentId=" + firstRedirectStudentId);
            } else {
                response.sendRedirect(request.getContextPath() + "/ProgressServlet");
            }
            return;

        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Ralat simpan rekod kelas: " + e.getMessage());
        }

        doGet(request, response);
    }

    private int resolveTeacherID(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        int teacherID = 102;
        if (session != null && session.getAttribute("teacherID") != null) {
            try {
                teacherID = Integer.parseInt(session.getAttribute("teacherID").toString());
            } catch (Exception ignored) {}
        }
        return teacherID;
    }

    private LearningProgress buildLearningProgress(
            int studentID, int teacherID, String progressDate,
            String readingTopic, int readingRating, String readingComment,
            String writingTopic, int writingRating, String writingComment,
            String countingTopic, int countingRating, String countingComment,
            String homeRecommendation) {

        double avgScale = (readingRating + writingRating + countingRating) / 3.0;
        double overallPercentage = Math.round((avgScale * 20.0) * 10.0) / 10.0;

        LearningProgress lp = new LearningProgress();
        lp.setStudentID(studentID);
        lp.setTeacherID(teacherID);
        lp.setProgressDate(progressDate);

        lp.setReadingTopic((readingTopic != null && !readingTopic.trim().isEmpty()) ? readingTopic.trim() : "Pentaksiran Reading");
        lp.setReadingRating(readingRating);
        lp.setReadingStatus(getStatusFromScale(readingRating));
        lp.setReadingComment(readingComment);

        lp.setWritingTopic((writingTopic != null && !writingTopic.trim().isEmpty()) ? writingTopic.trim() : "Pentaksiran Writing");
        lp.setWritingRating(writingRating);
        lp.setWritingStatus(getStatusFromScale(writingRating));
        lp.setWritingComment(writingComment);

        lp.setCountingTopic((countingTopic != null && !countingTopic.trim().isEmpty()) ? countingTopic.trim() : "Pentaksiran Counting");
        lp.setCountingRating(countingRating);
        lp.setCountingStatus(getStatusFromScale(countingRating));
        lp.setCountingComment(countingComment);

        lp.setProgressPercentage(overallPercentage);
        lp.setHomeRecommendation(homeRecommendation);
        return lp;
    }

    private int parseScale(String val) {
        if (val == null || val.trim().isEmpty()) return 4;
        try {
            int s = Integer.parseInt(val.trim());
            return (s >= 1 && s <= 5) ? s : 4;
        } catch (NumberFormatException e) {
            return 4;
        }
    }

    private String formatToOracleDate(String dateStr) {
        if (dateStr == null || dateStr.trim().isEmpty()) {
            return new java.text.SimpleDateFormat("dd-MM-yyyy").format(new java.util.Date());
        }
        String d = dateStr.trim();
        if (d.matches("\\d{4}-\\d{2}-\\d{2}")) {
            String[] parts = d.split("-");
            return parts[2] + "-" + parts[1] + "-" + parts[0];
        }
        return d;
    }

    private String getStatusFromScale(int scale) {
        switch (scale) {
            case 5: return "Mastered";
            case 4: return "Proficient";
            case 3: return "Developing";
            case 2: return "Emerging";
            default: return "Not Started";
        }
    }
}