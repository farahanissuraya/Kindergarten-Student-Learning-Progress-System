import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import util.DatabaseConnection;
import util.Lang;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebServlet("/LoginServlet")
public class LoginServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String action = request.getParameter("action");
        if ("resetPassword".equals(action)) {
            String resetEmail = request.getParameter("resetEmail");
            String currentRole = request.getParameter("role");
            if (currentRole == null || currentRole.isBlank()) currentRole = "Parent";

            request.setAttribute("prevRole", currentRole);
            request.setAttribute("successMessage",
                    Lang.t(request, "If ", "Jika e-mel ") + (resetEmail != null ? resetEmail.trim() : "") +
                    Lang.t(request, " is registered, a password reset link has been sent.", " berdaftar, pautan set semula kata laluan telah dihantar."));
            request.getRequestDispatcher("login.jsp").forward(request, response);
            return;
        }

        String role = request.getParameter("role");
        String email = request.getParameter("email");
        String password = request.getParameter("password");

        if (role == null || role.isBlank()) role = "Parent";
        if (email == null) email = "";

        if (email.isBlank() || password == null || password.isBlank()) {
            redirectWithError(response, Lang.t(request, "Please enter your email and password.", "Sila masukkan e-mel dan kata laluan."), role, email);
            return;
        }

        if ("Parent".equalsIgnoreCase(role.trim())) {
            authenticateParent(request, response, email, password);
        } else if ("Teacher".equalsIgnoreCase(role.trim()) || "Admin".equalsIgnoreCase(role.trim())) {
            authenticateTeacher(request, response, email, password, role.trim());
        } else {
            redirectWithError(response, Lang.t(request, "Invalid user role.", "Peranan pengguna tidak sah."), role, email);
        }
    }

    private void authenticateParent(HttpServletRequest request, HttpServletResponse response, String email, String password)
            throws IOException {

        String sql = "SELECT parentID, parentName, parentEmail, parentPhoneNumber " +
                     "FROM PARENT " +
                     "WHERE LOWER(TRIM(parentEmail)) = LOWER(?) AND parentPassword = ?";

        try (Connection con = DatabaseConnection.getConnection()) {
            if (con == null) {
                redirectWithError(response, Lang.t(request, "Could not connect to the database.", "Gagal menyambung ke pangkalan data."), "Parent", email);
                return;
            }

            try (PreparedStatement ps = con.prepareStatement(sql)) {
                ps.setString(1, email.trim());
                ps.setString(2, password);

                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        int parentID = rs.getInt("parentID");
                        String parentName = rs.getString("parentName");
                        String parentEmail = rs.getString("parentEmail");
                        String parentPhoneNumber = rs.getString("parentPhoneNumber");

                        HttpSession session = request.getSession(true);
                        session.setAttribute("role", "Parent");
                        session.setAttribute("userRole", "Parent");
                        session.setAttribute("userId", parentID);
                        session.setAttribute("userID", parentID);
                        session.setAttribute("userName", parentName);
                        session.setAttribute("userEmail", parentEmail);
                        session.setAttribute("parentId", parentID);
                        session.setAttribute("parentID", parentID);
                        session.setAttribute("parentName", parentName);
                        session.setAttribute("parentEmail", parentEmail);
                        session.setAttribute("parentPhoneNumber", parentPhoneNumber);

                        response.sendRedirect(request.getContextPath() + "/parentDashboard");
                    } else {
                        redirectWithError(response, Lang.t(request, "Incorrect email or password.", "E-mel atau kata laluan tidak sah."), "Parent", email);
                    }
                }
            }
        } catch (SQLException | ClassNotFoundException e) {
            e.printStackTrace();
            redirectWithError(response, Lang.t(request, "Database connection error: ", "Ralat sambungan pangkalan data: ") + e.getMessage(), "Parent", email);
        }
    }

    private void authenticateTeacher(HttpServletRequest request, HttpServletResponse response, String email, String password, String requestedRole)
            throws IOException {

        String sql = "SELECT teacherID, teacherName, teacherEmail, teacherPhoneNumber " +
                     "FROM TEACHER " +
                     "WHERE LOWER(TRIM(teacherEmail)) = LOWER(?) AND teacherPassword = ?";

        try (Connection con = DatabaseConnection.getConnection()) {
            if (con == null) {
                redirectWithError(response, Lang.t(request, "Could not connect to the database.", "Gagal menyambung ke pangkalan data."), requestedRole, email);
                return;
            }

            try (PreparedStatement ps = con.prepareStatement(sql)) {
                ps.setString(1, email.trim());
                ps.setString(2, password);

                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        int teacherID = rs.getInt("teacherID");
                        String teacherName = rs.getString("teacherName");
                        String teacherEmail = rs.getString("teacherEmail");
                        String teacherPhoneNumber = rs.getString("teacherPhoneNumber");

                        boolean isAdmin = (teacherID == 101)
                                || (teacherEmail != null && teacherEmail.trim().toLowerCase().startsWith("admin"));

                        if ("Admin".equalsIgnoreCase(requestedRole) && !isAdmin) {
                            redirectWithError(response, Lang.t(request, "Your account does not have Admin access.", "Akaun anda tidak mempunyai akses sebagai Admin."), requestedRole, email);
                            return;
                        }

                        HttpSession session = request.getSession(true);
                        session.setAttribute("userId", teacherID);
                        session.setAttribute("userID", teacherID);
                        session.setAttribute("userName", teacherName);
                        session.setAttribute("userEmail", teacherEmail);
                        session.setAttribute("teacherId", teacherID);
                        session.setAttribute("teacherID", teacherID);
                        session.setAttribute("teacherName", teacherName);
                        session.setAttribute("teacherEmail", teacherEmail);
                        session.setAttribute("teacherPhoneNumber", teacherPhoneNumber);

                        if ("Admin".equalsIgnoreCase(requestedRole)) {
                            session.setAttribute("adminId", teacherID);
                            session.setAttribute("adminID", teacherID);
                            session.setAttribute("role", "Admin");
                            session.setAttribute("userRole", "Admin");
                            response.sendRedirect(request.getContextPath() + "/adminDashboard");
                        } else {
                            session.setAttribute("role", "Teacher");
                            session.setAttribute("userRole", "Teacher");
                            response.sendRedirect(request.getContextPath() + "/teacherDashboard");
                        }
                    } else {
                        redirectWithError(response, Lang.t(request, "Incorrect email or password.", "E-mel atau kata laluan tidak sah."), requestedRole, email);
                    }
                }
            }
        } catch (SQLException | ClassNotFoundException e) {
            e.printStackTrace();
            redirectWithError(response, Lang.t(request, "Database connection error: ", "Ralat sambungan pangkalan data: ") + e.getMessage(), requestedRole, email);
        }
    }

    private void redirectWithError(HttpServletResponse response, String errorMessage, String role, String email) throws IOException {
        String redirectUrl = "login.jsp?error=" + url(errorMessage)
                + "&role=" + url(role)
                + "&email=" + url(email);
        response.sendRedirect(redirectUrl);
    }

    private String url(String s) {
        if (s == null) return "";
        return URLEncoder.encode(s, StandardCharsets.UTF_8);
    }
}