
import bean.LearningProgress;
import dao.LearningProgressDAO;
import util.Lang;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;

/**
 * Simpan Penilaian Mingguan 3M dari jadual satu halaman (createProgress.jsp).
 *
 * Parameter yang dihantar oleh borang:
 *   progressDate                     tarikh (yyyy-MM-dd), Isnin hingga Jumaat sahaja
 *   oldProgressDate                  tarikh asal rekod semasa menyunting
 *   readingTopic / writingTopic / countingTopic   tajuk yang dikongsi
 *   studentIDs                       senarai ID murid yang hadir, contoh "301,302,305"
 *   read_{id} / write_{id} / count_{id}           skala 1-5 bagi setiap murid
 *   readComment_{id} / writeComment_{id} / countComment_{id}   komen (pilihan)
 *   home_{id}                        aktiviti di rumah khas untuk murid (pilihan)
 *   defaultHome                      aktiviti di rumah untuk seluruh kelas (pilihan)
 *   editProgressID_{id}              jika ada, rekod lama dikemas kini (bukan tambah baharu)
 */
@WebServlet("/createProgress")
public class CreateProgressServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.getRequestDispatcher("createProgress.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");

        String idsRaw = request.getParameter("studentIDs");
        if (idsRaw == null || idsRaw.trim().isEmpty()) {
            request.setAttribute("errorMessage", Lang.t(request, "No students selected to save.", "Tiada murid dipilih untuk disimpan."));
            doGet(request, response);
            return;
        }

        String readingTopic = clean(request.getParameter("readingTopic"));
        String writingTopic = clean(request.getParameter("writingTopic"));
        String countingTopic = clean(request.getParameter("countingTopic"));
        if (readingTopic.isEmpty() || writingTopic.isEmpty() || countingTopic.isEmpty()) {
            request.setAttribute("errorMessage", Lang.t(request, "Please fill in the Reading, Writing and Counting topics.", "Sila isi tajuk Membaca, Menulis dan Mengira."));
            doGet(request, response);
            return;
        }

        // Tadika cuti Sabtu dan Ahad (rekod lama yang tarikhnya tidak diubah masih boleh disunting)
        String chosenDate = clean(request.getParameter("progressDate"));
        if (isWeekend(chosenDate) && !chosenDate.equals(clean(request.getParameter("oldProgressDate")))) {
            request.setAttribute("errorMessage", Lang.t(request, "The kindergarten is closed on Saturday and Sunday. Please choose a date from Monday to Friday.", "Tadika cuti pada Sabtu dan Ahad. Sila pilih tarikh Isnin hingga Jumaat."));
            doGet(request, response);
            return;
        }

        // Tiada lagi nilai lalai: setiap murid mesti dinilai oleh cikgu bagi ketiga-tiga bidang
        int notRated = 0;
        for (String part : idsRaw.split(",")) {
            String sidStr = part.trim();
            if (sidStr.isEmpty()) continue;
            if (parseScale(request.getParameter("read_" + sidStr)) == 0
                    || parseScale(request.getParameter("write_" + sidStr)) == 0
                    || parseScale(request.getParameter("count_" + sidStr)) == 0) {
                notRated++;
            }
        }
        if (notRated > 0) {
            request.setAttribute("errorMessage", notRated + Lang.t(request, " student(s) not fully assessed. Choose one number for Reading, Writing and Counting for each student who is present.", " murid belum lengkap dinilai. Pilih satu nombor bagi Membaca, Menulis dan Mengira untuk setiap murid yang hadir."));
            doGet(request, response);
            return;
        }

        String progressDate = formatToOracleDate(chosenDate);
        String defaultHome = clean(request.getParameter("defaultHome"));
        int teacherID = resolveTeacherID(request);

        LearningProgressDAO dao = new LearningProgressDAO();
        int saved = 0, failed = 0, firstStudentId = -1;

        for (String part : idsRaw.split(",")) {
            String sidStr = part.trim();
            if (sidStr.isEmpty()) continue;

            int sid;
            try {
                sid = Integer.parseInt(sidStr);
            } catch (NumberFormatException e) {
                continue;
            }
            if (firstStudentId == -1) firstStudentId = sid;

            String home = clean(request.getParameter("home_" + sid));
            if (home.isEmpty()) home = defaultHome;

            LearningProgress lp = buildLearningProgress(
                    sid, teacherID, progressDate,
                    readingTopic, parseScale(request.getParameter("read_" + sid)), clean(request.getParameter("readComment_" + sid)),
                    writingTopic, parseScale(request.getParameter("write_" + sid)), clean(request.getParameter("writeComment_" + sid)),
                    countingTopic, parseScale(request.getParameter("count_" + sid)), clean(request.getParameter("countComment_" + sid)),
                    home);

            try {
                int editId = parseIntOrZero(request.getParameter("editProgressID_" + sid));
                boolean ok;
                if (editId > 0) {
                    lp.setProgressID(editId);
                    ok = dao.updateLearningProgress(lp);
                } else {
                    ok = dao.addLearningProgress(lp);
                }
                if (ok) saved++; else failed++;
            } catch (Exception e) {
                e.printStackTrace();
                failed++;
            }
        }

        if (failed > 0) {
            request.setAttribute("errorMessage",
                    saved + Lang.t(request, " record(s) saved, but ", " rekod disimpan, tetapi ") + failed + Lang.t(request, " failed. Please check and try again.", " rekod gagal. Sila semak dan cuba lagi."));
            doGet(request, response);
            return;
        }


        String redirect = request.getContextPath() + "/ProgressServlet";
        if (firstStudentId > 0) redirect += "?studentId=" + firstStudentId;
        response.sendRedirect(redirect);
    }

    // ------------------------------------------------------------------

    private int resolveTeacherID(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session != null && session.getAttribute("teacherID") != null) {
            int id = parseIntOrZero(session.getAttribute("teacherID").toString());
            if (id > 0) return id;
        }
        return 102; // guru lalai (sama seperti versi asal)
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

        lp.setReadingTopic(readingTopic);
        lp.setReadingRating(readingRating);
        lp.setReadingStatus(getStatusFromScale(readingRating));
        lp.setReadingComment(readingComment);

        lp.setWritingTopic(writingTopic);
        lp.setWritingRating(writingRating);
        lp.setWritingStatus(getStatusFromScale(writingRating));
        lp.setWritingComment(writingComment);

        lp.setCountingTopic(countingTopic);
        lp.setCountingRating(countingRating);
        lp.setCountingStatus(getStatusFromScale(countingRating));
        lp.setCountingComment(countingComment);

        lp.setProgressPercentage(overallPercentage);
        lp.setHomeRecommendation(homeRecommendation);
        return lp;
    }

    private String clean(String s) {
        return s == null ? "" : s.trim();
    }

    private int parseIntOrZero(String s) {
        try {
            return (s == null || s.trim().isEmpty()) ? 0 : Integer.parseInt(s.trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    /** Skala 1 hingga 5. Pulangkan 0 jika cikgu belum pilih (tiada nilai lalai). */
    private int parseScale(String val) {
        int s = parseIntOrZero(val);
        return (s >= 1 && s <= 5) ? s : 0;
    }

    /** Benar jika tarikh yyyy-MM-dd jatuh pada Sabtu/Ahad. Tarikh kosong dikira sebagai hari ini. */
    private boolean isWeekend(String isoDate) {
        try {
            LocalDate d = isoDate.isEmpty() ? LocalDate.now() : LocalDate.parse(isoDate);
            return d.getDayOfWeek().getValue() > 5;   // 6 = Sabtu, 7 = Ahad
        } catch (DateTimeParseException e) {
            return false;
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
