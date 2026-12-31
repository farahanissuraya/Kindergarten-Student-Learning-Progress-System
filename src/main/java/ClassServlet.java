import bean.Class;
import bean.Teacher;
import dao.ClassDAO;
import dao.TeacherDAO;
import util.Lang;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Bahagian Kelas (Admin sahaja).
 *   GET  /ClassServlet                         senarai kelas (class.jsp)
 *   GET  /ClassServlet?classId=X               murid dalam kelas X (classDetail.jsp)
 *   POST /ClassServlet action=addClass          tambah kelas baharu (guru wajib)
 *   POST /ClassServlet action=updateClass       tukar nama dan tahun akademik kelas
 *   POST /ClassServlet action=deleteClass       padam kelas yang tiada murid
 *   POST /ClassServlet action=changeTeacher     tukar guru kelas
 *   POST /ClassServlet action=swapTeachers      dua guru bertukar kelas sesama sendiri
 */
@WebServlet("/ClassServlet")
public class ClassServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private final ClassDAO classDAO = new ClassDAO();
    private final TeacherDAO teacherDAO = new TeacherDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        if (!isAdmin(request)) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        int classId = parseInt(request.getParameter("classId"));
        String page = "/class.jsp";

        try {
            List<Class> classList = classDAO.getAllClasses();

            // Guru biasa sahaja (bukan akaun admin) boleh dijadikan guru kelas
            List<Teacher> teachers = new ArrayList<>();
            Map<Integer, String> teacherNames = new HashMap<>();
            for (Teacher t : teacherDAO.getAllTeachers()) {
                teacherNames.put(t.getTeacherID(), t.getTeacherName());
                if (!isAdminAccount(t)) teachers.add(t);
            }

            // Minggu semasa dalam bulan (1 hingga 4), sama seperti Papan Pemuka admin
            LocalDate today = LocalDate.now();
            int weekNo = Math.min(4, ((today.getDayOfMonth() - 1) / 7) + 1);
            LocalDate weekStart = today.withDayOfMonth((weekNo - 1) * 7 + 1);
            LocalDate weekEnd = (weekNo == 4) ? today.withDayOfMonth(today.lengthOfMonth())
                                              : today.withDayOfMonth(weekNo * 7);
            Map<Integer, Integer> assessed = classDAO.getAssessedCountByClass(weekStart, weekEnd);

            request.setAttribute("classList", classList);
            request.setAttribute("teachers", teachers);
            request.setAttribute("teacherNames", teacherNames);
            request.setAttribute("assessed", assessed);
            request.setAttribute("weekNo", weekNo);

            if (classId > 0) {
                Class current = null;
                for (Class c : classList) {
                    if (c.getClassID() == classId) current = c;
                }
                if (current == null) {
                    response.sendRedirect(request.getContextPath() + "/ClassServlet");
                    return;
                }
                request.setAttribute("currentClass", current);
                request.setAttribute("students", classDAO.getStudentsByClass(classId));
                page = "/classDetail.jsp";
            }
        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("loadError", Lang.t(request, "Could not read class data: ", "Tidak dapat membaca data kelas: ") + e.getMessage());
        }

        request.setAttribute("activeTab", "class");
        request.getRequestDispatcher(page).forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        if (!isAdmin(request)) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String action = request.getParameter("action");
        int classID = parseInt(request.getParameter("classID"));
        int teacherID = parseInt(request.getParameter("teacherID"));
        // Kembali ke halaman murid kelas jika borang dihantar dari situ
        String back = "detail".equals(request.getParameter("from")) && classID > 0 ? "classId=" + classID + "&" : "";
        String result;

        try {
            if ("addClass".equals(action)) {
                String name = request.getParameter("className") == null ? "" : request.getParameter("className").trim();
                int year = parseInt(request.getParameter("academicYear"));

                if (name.isEmpty() || year < 2000 || year > 2100) {
                    result = "error=invalid";
                } else if (teacherID <= 0) {
                    // Ikut domain class diagram: setiap Class mesti ada tepat 1 guru
                    result = "error=noTeacher";
                } else if (classDAO.teacherHasClass(teacherID)) {
                    // Kelas baharu hanya untuk guru yang belum ada kelas
                    result = "error=teacherBusy";
                } else if (classDAO.nameExists(name, year)) {
                    result = "error=duplicate";
                } else {
                    Class c = new Class();
                    c.setClassName(name);
                    c.setAcademicYear(year);
                    c.setTeacherID(teacherID);
                    result = classDAO.addClass(c) ? "msg=added" : "error=saveFailed";
                }

            } else if ("updateClass".equals(action)) {
                String name = request.getParameter("className") == null ? "" : request.getParameter("className").trim();
                int year = parseInt(request.getParameter("academicYear"));

                if (classID <= 0 || name.isEmpty() || year < 2000 || year > 2100) {
                    result = "error=invalid";
                } else if (classDAO.nameExists(name, year, classID)) {
                    result = "error=duplicate";
                } else {
                    result = classDAO.updateClass(classID, name, year) ? "msg=updated" : "error=saveFailed";
                }

            } else if ("deleteClass".equals(action)) {
                if (classDAO.countStudents(classID) > 0) {
                    result = "error=hasStudents";
                } else {
                    result = classDAO.deleteClass(classID) ? "msg=deleted" : "error=saveFailed";
                }

            } else if ("changeTeacher".equals(action)) {
                if (classID <= 0 || teacherID <= 0) {
                    result = "error=noTeacher";
                } else if (classDAO.teacherHasClass(teacherID)) {
                    // Seorang guru untuk satu kelas sahaja
                    result = "error=teacherBusy";
                } else {
                    result = classDAO.changeTeacher(classID, teacherID) ? "msg=changed" : "error=saveFailed";
                }

            } else if ("swapTeachers".equals(action)) {
                Class a = classDAO.getClassById(classID);
                Class b = classDAO.getClassById(parseInt(request.getParameter("otherClassID")));
                // Guru kelas B mesti masih guru yang dipilih dalam borang
                boolean ok = a != null && b != null
                        && a.getClassID() != b.getClassID()
                        && a.getTeacherID() > 0 && b.getTeacherID() > 0
                        && a.getTeacherID() != b.getTeacherID()
                        && b.getTeacherID() == teacherID;
                result = ok && classDAO.swapTeachers(a, b) ? "msg=swapped" : "error=saveFailed";

            } else {
                result = "error=unknown";
            }
        } catch (Exception e) {
            e.printStackTrace();
            result = "error=saveFailed";
        }

        response.sendRedirect(request.getContextPath() + "/ClassServlet?" + back + result);
    }

    // ------------------------------------------------------------------

    private boolean isAdmin(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session == null) return false;
        Object role = session.getAttribute("role");
        if (role == null) role = session.getAttribute("userRole");
        return role != null && ("Admin".equalsIgnoreCase(role.toString()) || "Administrator".equalsIgnoreCase(role.toString()));
    }

    /** Peraturan yang sama seperti LoginServlet: ID 101 atau e-mel bermula "admin". */
    private boolean isAdminAccount(Teacher t) {
        String email = t.getTeacherEmail();
        return t.getTeacherID() == 101 || (email != null && email.trim().toLowerCase().startsWith("admin"));
    }

    private int parseInt(String s) {
        try {
            return (s == null || s.trim().isEmpty()) ? 0 : Integer.parseInt(s.trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }
}
