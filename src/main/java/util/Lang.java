package util;

import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;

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
