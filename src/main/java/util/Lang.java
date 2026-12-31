package util;

import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;

import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;

/**
 * Pilihan bahasa sistem: English ("en") atau Bahasa Melayu ("ms").
 *
 * Cara guna dalam JSP:
 *   <%@ page import="util.Lang"%>
 *   <%= Lang.t(request, "Save", "Simpan") %>
 */
public class Lang {

    public static final String COOKIE_NAME = "lang";
    public static final String DEFAULT_LANG = "en";   // bahasa apabila pengguna belum memilih

    private Lang() {}

    /** Pulangkan "en" atau "ms" berdasarkan cookie pengguna. */
    public static String get(HttpServletRequest request) {
        Cookie[] cookies = request.getCookies();
        if (cookies != null) {
            for (Cookie c : cookies) {
                if (COOKIE_NAME.equals(c.getName()) && isValid(c.getValue())) {
                    return c.getValue();
                }
            }
        }
        return DEFAULT_LANG;
    }

    public static boolean isMalay(HttpServletRequest request) {
        return "ms".equals(get(request));
    }

    public static boolean isValid(String lang) {
        return "en".equals(lang) || "ms".equals(lang);
    }

    /** Pilih teks ikut bahasa semasa. */
    public static String t(HttpServletRequest request, String english, String malay) {
        return isMalay(request) ? malay : english;
    }

    /** Nama bulan penuh: indeks 0 ialah Januari. */
    public static String[] months(HttpServletRequest request) {
        return isMalay(request)
                ? new String[] {"Januari", "Februari", "Mac", "April", "Mei", "Jun",
                                "Julai", "Ogos", "September", "Oktober", "November", "Disember"}
                : new String[] {"January", "February", "March", "April", "May", "June",
                                "July", "August", "September", "October", "November", "December"};
    }

    /** Nama bulan ringkas: indeks 0 ialah Jan. */
    public static String[] monthsShort(HttpServletRequest request) {
        return isMalay(request)
                ? new String[] {"Jan", "Feb", "Mac", "Apr", "Mei", "Jun", "Jul", "Ogo", "Sep", "Okt", "Nov", "Dis"}
                : new String[] {"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"};
    }

    /** Bilangan dengan perkataan: "1 student", "3 students" atau "3 murid". */
    public static String count(HttpServletRequest request, int n, String one, String many, String malay) {
        return n + " " + (isMalay(request) ? malay : (n == 1 ? one : many));
    }

    /** Nama hari: indeks 1 ialah Isnin, 7 ialah Ahad (ikut DayOfWeek). */
    public static String[] days(HttpServletRequest request) {
        return isMalay(request)
                ? new String[] {"", "Isnin", "Selasa", "Rabu", "Khamis", "Jumaat", "Sabtu", "Ahad"}
                : new String[] {"", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"};
    }

    /** Status penilaian untuk paparan. Nilai dalam LEARNINGPROGRESS kekal dalam English. */
    public static String status(HttpServletRequest request, String status) {
        if ("Mastered".equalsIgnoreCase(status)) return t(request, "Mastered", "Cemerlang");
        if ("Proficient".equalsIgnoreCase(status)) return t(request, "Proficient", "Mahir");
        if ("Developing".equalsIgnoreCase(status)) return t(request, "Developing", "Berkembang");
        if ("Emerging".equalsIgnoreCase(status)) return t(request, "Emerging", "Mula Berkembang");
        if ("Not Started".equalsIgnoreCase(status)) return t(request, "Not Started", "Belum Menguasai");
        return status;
    }

    /** Kategori berita untuk paparan. Nilai dalam NEWS kekal dalam English. */
    public static String newsCategory(HttpServletRequest request, String category) {
        if ("All".equalsIgnoreCase(category)) return t(request, "All", "Semua");
        if ("Alert".equalsIgnoreCase(category)) return t(request, "Alert", "Amaran");
        if ("Announcement".equalsIgnoreCase(category)) return t(request, "Announcement", "Pengumuman");
        if ("Event".equalsIgnoreCase(category)) return t(request, "Event", "Acara");
        if ("Holiday".equalsIgnoreCase(category)) return t(request, "Holiday", "Cuti");
        if ("Nutrition".equalsIgnoreCase(category)) return t(request, "Nutrition", "Pemakanan");
        return t(request, "Academic Focus", "Fokus Akademik");
    }

    /** Tarikh dalam perbualan: Hari ini, Semalam, nama hari (minggu ini), atau 30 Disember 2026. */
    public static String chatDate(HttpServletRequest request, Timestamp sent) {
        LocalDate date = sent.toLocalDateTime().toLocalDate();
        long daysAgo = ChronoUnit.DAYS.between(date, LocalDate.now());
        if (daysAgo == 0) return t(request, "Today", "Hari ini");
        if (daysAgo == 1) return t(request, "Yesterday", "Semalam");
        if (daysAgo > 1 && daysAgo < 7) return days(request)[date.getDayOfWeek().getValue()];
        return date.getDayOfMonth() + " " + months(request)[date.getMonthValue() - 1] + " " + date.getYear();
    }

    /** Versi pendek untuk senarai kenalan: masa jika hari ini, 30/12/2026 jika sudah lama. */
    public static String chatDateShort(HttpServletRequest request, Timestamp sent) {
        LocalDate date = sent.toLocalDateTime().toLocalDate();
        long daysAgo = ChronoUnit.DAYS.between(date, LocalDate.now());
        if (daysAgo == 0) return sent.toLocalDateTime().format(DateTimeFormatter.ofPattern("hh:mm a"));
        if (daysAgo > 0 && daysAgo < 7) return chatDate(request, sent);
        return date.format(DateTimeFormatter.ofPattern("dd/MM/yyyy"));
    }

    /** Nama peranan untuk paparan. Nilai dalam session tidak berubah. */
    public static String role(HttpServletRequest request, String role) {
        if ("Admin".equalsIgnoreCase(role) || "Administrator".equalsIgnoreCase(role)) {
            return t(request, "Admin", "Pentadbir");
        }
        if ("Teacher".equalsIgnoreCase(role)) return t(request, "Teacher", "Guru");
        if ("Parent".equalsIgnoreCase(role)) return t(request, "Parent", "Ibu Bapa");
        return role;
    }
}
