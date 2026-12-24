import java.io.IOException;
import java.net.URI;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import util.Lang;

/** Simpan pilihan bahasa dalam cookie, kemudian kembali ke halaman tadi. */
@WebServlet("/LanguageServlet")
public class LanguageServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        String lang = request.getParameter("lang");
        if (Lang.isValid(lang)) {
            Cookie cookie = new Cookie(Lang.COOKIE_NAME, lang);
            cookie.setPath("/");
            cookie.setMaxAge(60 * 60 * 24 * 365);   // ingat selama setahun
            cookie.setHttpOnly(true);
            response.addCookie(cookie);
        }
        response.sendRedirect(previousPage(request));
    }

    /** Halaman sebelum ini. Hanya halaman dalam sistem ini diterima. */
    private String previousPage(HttpServletRequest request) {
        String home = request.getContextPath() + "/login.jsp";
        String referer = request.getHeader("Referer");
        if (referer == null) return home;
        try {
            URI uri = URI.create(referer);
            String path = uri.getRawPath();
            if (path == null || path.startsWith("//")
                    || !path.startsWith(request.getContextPath() + "/")
                    || path.endsWith("/LanguageServlet")) {
                return home;
            }
            // Halaman log masuk: buang mesej ralat lama daripada URL
            if (path.endsWith("/login.jsp") || path.endsWith("/LoginServlet")) {
                return home;
            }
            return uri.getRawQuery() == null ? path : path + "?" + uri.getRawQuery();
        } catch (IllegalArgumentException e) {
            return home;
        }
    }
}
