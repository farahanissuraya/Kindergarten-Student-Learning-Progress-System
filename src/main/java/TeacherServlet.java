import bean.Class;
import bean.Teacher;
import dao.TeacherDAO;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/TeacherServlet")
public class TeacherServlet extends HttpServlet {

    private final TeacherDAO teacherDAO = new TeacherDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isAdmin(session)) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String action = request.getParameter("action");

        // 1. HALAMAN DAFTAR GURU (2 LANGKAH)
        if ("register".equals(action)) {
            showRegisterForm(request, response, session);
            return;
        }

        // 2. HALAMAN LIHAT PROFIL GURU (viewTeacher.jsp)
        if ("view".equals(action)) {
            try {
                int teacherID = Integer.parseInt(request.getParameter("id"));
                Teacher teacher = teacherDAO.getTeacherById(teacherID);
                if (teacher == null || TeacherDAO.isAdminAccount(teacher)) {
                    response.sendRedirect(request.getContextPath() + "/TeacherServlet?error=notFound");
                    return;
                }

                bean.Class assignedClass = null;
                int studentCount = 0;
                for (bean.Class c : teacherDAO.getAllClasses()) {
                    if (c.getTeacherID() == teacherID) {
                        assignedClass = c;
                        studentCount = teacherDAO.getStudentCountByClass(c.getClassID());
                        break;
                    }
                }

                Integer adminId = (teacher.getAdminID() != null) ? teacher.getAdminID() : 101;
                request.setAttribute("teacher", teacher);
                request.setAttribute("assignedClass", assignedClass);
                request.setAttribute("studentCount", studentCount);
                request.setAttribute("adminBadgeText", resolveAdminBadge(session, adminId));

                request.getRequestDispatcher("/viewTeacher.jsp").forward(request, response);
                return;
            } catch (Exception e) {
                e.printStackTrace();
            }
            response.sendRedirect(request.getContextPath() + "/TeacherServlet");
            return;
        }

        // 3. HALAMAN EDIT GURU (editTeacher.jsp)
        if ("edit".equals(action)) {
            try {
                int teacherID = Integer.parseInt(request.getParameter("id"));
                Teacher teacher = teacherDAO.getTeacherById(teacherID);
                if (teacher == null || TeacherDAO.isAdminAccount(teacher)) {
                    response.sendRedirect(request.getContextPath() + "/TeacherServlet?error=notFound");
                    return;
                }

                Integer adminId = (teacher.getAdminID() != null) ? teacher.getAdminID() : 101;
                request.setAttribute("teacher", teacher);
                request.setAttribute("adminBadgeText", resolveAdminBadge(session, adminId));

                request.getRequestDispatcher("/editTeacher.jsp").forward(request, response);
                return;
            } catch (Exception e) {
                e.printStackTrace();
            }
            response.sendRedirect(request.getContextPath() + "/TeacherServlet");
            return;
        }

        // 4. PAPARAN LALAI: SENARAI GURU (teacher.jsp)
        try {
            // Akaun admin tidak dipaparkan sebagai guru
            List<Teacher> teacherList = teacherDAO.getRegularTeachers();
            List<bean.Class> classList = teacherDAO.getAllClasses();

            Map<Integer, bean.Class> teacherClassMap = new HashMap<>();
            for (bean.Class c : classList) {
                teacherClassMap.putIfAbsent(c.getTeacherID(), c);
            }

            int assignedCount = 0;
            for (Teacher t : teacherList) {
                if (teacherClassMap.containsKey(t.getTeacherID())) {
                    assignedCount++;
                }
            }
            int unassignedCount = teacherList.size() - assignedCount;

            request.setAttribute("teacherList", teacherList);
            request.setAttribute("teacherClassMap", teacherClassMap);
            request.setAttribute("assignedCount", assignedCount);
            request.setAttribute("unassignedCount", unassignedCount);
        } catch (Exception e) {
            e.printStackTrace();
        }

        request.getRequestDispatcher("/teacher.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        if (!isAdmin(session)) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String action = request.getParameter("action");

        // Akaun admin tidak boleh diubah, ditukar kata laluan atau dipadam dari halaman Guru
        if ("updateTeacher".equals(action) || "resetPassword".equals(action) || "deleteTeacher".equals(action)) {
            try {
                Teacher target = teacherDAO.getTeacherById(Integer.parseInt(request.getParameter("teacherID")));
                if (target == null || TeacherDAO.isAdminAccount(target)) {
                    response.sendRedirect(request.getContextPath() + "/TeacherServlet?error=notFound");
                    return;
                }
            } catch (Exception e) {
                e.printStackTrace();
                response.sendRedirect(request.getContextPath() + "/TeacherServlet?error=notFound");
                return;
            }
        }

        if ("registerTeacher".equals(action)) {
            String name = request.getParameter("teacherName");
            String email = request.getParameter("teacherEmail");
            String phone = request.getParameter("teacherPhoneNumber");
            String password = request.getParameter("teacherPassword");
            String ic = request.getParameter("teacherIC");
            String address = request.getParameter("teacherAddress");

            Integer adminId = getSessionAdminId(session);
            if (name != null && !name.trim().isEmpty() && email != null && !email.trim().isEmpty()) {
                try {
                    // IC sudah wujud: kembali ke borang, maklumat Langkah 1 dikekalkan
                    if (teacherDAO.isIcTaken(ic, 0)) {
                        request.setAttribute("icExists", true);
                        showRegisterForm(request, response, session);
                        return;
                    }

                    Teacher t = new Teacher();
                    t.setTeacherName(name.trim());
                    t.setTeacherEmail(email.trim());
                    t.setTeacherPhoneNumber(phone != null ? phone.trim() : "");
                    t.setTeacherPassword((password != null && !password.isEmpty()) ? password : "teacher123");
                    t.setTeacherIC(ic != null ? ic.trim() : "");
                    t.setTeacherAddress(address != null ? address.trim() : "");
                    t.setAdminID(adminId);

                    if (teacherDAO.addTeacher(t)) {
                        response.sendRedirect(request.getContextPath() + "/TeacherServlet?msg=registered");
                        return;
                    }
                } catch (Exception e) {
                    e.printStackTrace();
                }
            }
            response.sendRedirect(request.getContextPath() + "/TeacherServlet?error=registerFailed");
            return;

        } else if ("updateTeacher".equals(action)) {
            try {
                int teacherID = Integer.parseInt(request.getParameter("teacherID"));
                String name = request.getParameter("teacherName");
                String email = request.getParameter("teacherEmail");
                String phone = request.getParameter("teacherPhoneNumber");
                String ic = request.getParameter("teacherIC");
                String address = request.getParameter("teacherAddress");

                if (teacherDAO.isIcTaken(ic, teacherID)) {
                    response.sendRedirect(request.getContextPath() + "/TeacherServlet?action=edit&id=" + teacherID + "&error=icExists");
                    return;
                }

                Teacher existing = teacherDAO.getTeacherById(teacherID);
                if (existing != null && name != null && !name.trim().isEmpty() && email != null && !email.trim().isEmpty()) {
                    existing.setTeacherName(name.trim());
                    existing.setTeacherEmail(email.trim());
                    existing.setTeacherPhoneNumber(phone != null ? phone.trim() : "");
                    existing.setTeacherIC(ic != null ? ic.trim() : "");
                    existing.setTeacherAddress(address != null ? address.trim() : "");

                    if (teacherDAO.updateTeacher(existing)) {
                        response.sendRedirect(request.getContextPath() + "/TeacherServlet?action=view&id=" + teacherID + "&msg=updated");
                        return;
                    }
                }
                response.sendRedirect(request.getContextPath() + "/TeacherServlet?action=edit&id=" + teacherID + "&error=updateFailed");
                return;
            } catch (Exception e) {
                e.printStackTrace();
            }

        } else if ("resetPassword".equals(action)) {
            try {
                int teacherID = Integer.parseInt(request.getParameter("teacherID"));
                String newPass = request.getParameter("newPassword");
                String returnTo = request.getParameter("returnTo");

                if (newPass != null && !newPass.trim().isEmpty() && teacherDAO.resetTeacherPassword(teacherID, newPass.trim())) {
                    String target = "edit".equals(returnTo) ? "edit" : "view";
                    response.sendRedirect(request.getContextPath() + "/TeacherServlet?action=" + target + "&id=" + teacherID + "&msg=passReset");
                    return;
                }
            } catch (Exception e) {
                e.printStackTrace();
            }

        } else if ("deleteTeacher".equals(action)) {
            try {
                int teacherID = Integer.parseInt(request.getParameter("teacherID"));
                String blocker = teacherDAO.getDeleteBlocker(teacherID);
                if (blocker != null) {
                    response.sendRedirect(request.getContextPath() + "/TeacherServlet?error=" + blocker + "&id=" + teacherID);
                    return;
                }
                if (teacherDAO.deleteTeacher(teacherID)) {
                    response.sendRedirect(request.getContextPath() + "/TeacherServlet?msg=deleted");
                    return;
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
            response.sendRedirect(request.getContextPath() + "/TeacherServlet?error=deleteFailed");
            return;
        }

        response.sendRedirect(request.getContextPath() + "/TeacherServlet");
    }

    private void showRegisterForm(HttpServletRequest request, HttpServletResponse response, HttpSession session)
            throws ServletException, IOException {
        try {
            List<Teacher> existingTeachers = teacherDAO.getAllTeachers();
            int maxId = 100;
            for (Teacher t : existingTeachers) {
                if (t.getTeacherID() > maxId) {
                    maxId = t.getTeacherID();
                }
            }
            int nextId = maxId + 1;
            request.setAttribute("nextStaffCode", String.format("STF-%04d", nextId));
            request.setAttribute("adminBadgeText", resolveAdminBadge(session, 101));
        } catch (Exception e) {
            e.printStackTrace();
        }
        request.getRequestDispatcher("/registerTeacher.jsp").forward(request, response);
    }

    private boolean isAdmin(HttpSession session) {
        if (session == null) return false;
        Object role = session.getAttribute("role");
        if (role == null) role = session.getAttribute("userRole");
        return role != null && ("Admin".equalsIgnoreCase(role.toString()) || "Administrator".equalsIgnoreCase(role.toString()));
    }

    private Integer getSessionAdminId(HttpSession session) {
        int adminId = 101;
        if (session != null) {
            Object aidObj = session.getAttribute("adminID");
            if (aidObj == null) aidObj = session.getAttribute("adminId");
            if (aidObj == null) aidObj = session.getAttribute("userID");
            if (aidObj == null) aidObj = session.getAttribute("userId");
            if (aidObj != null) {
                try {
                    adminId = Integer.parseInt(aidObj.toString());
                } catch (NumberFormatException ignored) {}
            }
        }
        return adminId;
    }

    private String resolveAdminBadge(HttpSession session, int adminId) {
        String adminName = "Principal Ward";
        try {
            Teacher adminRec = teacherDAO.getTeacherById(adminId);
            if (adminRec != null && adminRec.getTeacherName() != null) {
                adminName = adminRec.getTeacherName();
            } else if (session != null && session.getAttribute("userName") != null) {
                adminName = session.getAttribute("userName").toString();
            }
        } catch (Exception ignored) {}
        return String.format("ADM-%03d · %s", adminId, adminName);
    }
}