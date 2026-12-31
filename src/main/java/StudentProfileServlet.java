import bean.LearningProgress;
import bean.Parent;
import bean.Student;
import dao.ClassDAO;
import dao.LearningProgressDAO;
import dao.ParentDAO;
import dao.StudentDAO;
import util.DatabaseConnection;
import util.Lang;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

/** Profil murid (admin dan guru) dan borang edit murid (admin sahaja). */
@WebServlet("/studentProfile")
public class StudentProfileServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private final StudentDAO studentDAO = new StudentDAO();
    private final ParentDAO parentDAO = new ParentDAO();
    private final LearningProgressDAO progressDAO = new LearningProgressDAO();
    private final ClassDAO classDAO = new ClassDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        // Halaman ini ada no. IC dan alamat, jadi hanya admin dan guru boleh buka
        HttpSession session = request.getSession(false);
        Object role = (session == null) ? null : session.getAttribute("role");
        if (role == null || !("Admin".equalsIgnoreCase(role.toString()) || "Teacher".equalsIgnoreCase(role.toString()))) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        try {
            int studentID = Integer.parseInt(request.getParameter("studentId").trim());
            Student student = studentDAO.getStudentById(studentID);

            if (student != null) {
                Parent parent = parentDAO.getParentById(student.getParentID());

                if ("edit".equals(request.getParameter("action"))) {
                    if (isAdmin(session)) {
                        showEditForm(request, response, student, parent);
                    } else {
                        response.sendRedirect(request.getContextPath() + "/studentProfile?studentId=" + studentID);
                    }
                    return;
                }

                List<LearningProgress> records = progressDAO.getProgressByStudentId(studentID);

                request.setAttribute("student", student);
                request.setAttribute("parent", parent);
                request.setAttribute("records", records);
                // Kiraan yang sama dengan kad di Direktori Murid
                request.setAttribute("avgProgress", progressDAO.getAvgProgressMap().getOrDefault(studentID, 0.0));
                request.setAttribute("domainAvg", progressDAO.getDomainAvgMap().getOrDefault(studentID, new double[3]));
                loadClass(request, student.getClassID());
                request.setAttribute("activeTab", "directory");
                request.setAttribute("isAdmin", isAdmin(session));

                request.getRequestDispatcher("/studentProfile.jsp").forward(request, response);
                return;
            }
        } catch (NumberFormatException | NullPointerException e) {
            // studentId tiada atau bukan nombor: kembali ke direktori
        } catch (Exception e) {
            e.printStackTrace();
        }
        response.sendRedirect(request.getContextPath() + "/StudentDirectoryServlet");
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

        try {
            int studentID = Integer.parseInt(request.getParameter("studentId").trim());
            Student student = studentDAO.getStudentById(studentID);
            Parent parent = (student == null) ? null : parentDAO.getParentById(student.getParentID());
            if (student == null || parent == null) {
                response.sendRedirect(request.getContextPath() + "/StudentDirectoryServlet");
                return;
            }

            int oldClassID = student.getClassID();
            student.setStudentName(param(request, "studentName"));
            student.setStudentIC(param(request, "studentIC"));
            student.setStudentGender("Girl".equals(param(request, "studentGender")) ? "Girl" : "Boy");
            student.setStudentAge(number(request, "studentAge"));
            student.setClassID(number(request, "classID"));
            parent.setParentName(param(request, "parentName"));
            parent.setParentEmail(param(request, "parentEmail"));
            parent.setParentPhoneNumber(param(request, "parentPhone"));
            parent.setParentAddress(param(request, "parentAddress"));

            String error = null;
            if (student.getStudentName().isEmpty() || parent.getParentName().isEmpty()
                    || parent.getParentEmail().isEmpty() || parent.getParentPhoneNumber().isEmpty()
                    || student.getStudentAge() < 4 || student.getStudentAge() > 6 || student.getClassID() <= 0) {
                error = Lang.t(request, "Please fill in all the required fields.", "Sila isi semua ruang yang wajib.");
            } else if (parentDAO.isEmailTaken(parent.getParentEmail(), parent.getParentID())) {
                error = Lang.t(request, "This email is already used by another guardian.", "Emel ini sudah digunakan oleh penjaga lain.");
            } else if (student.getClassID() != oldClassID && classDAO.isFull(student.getClassID())) {
                error = Lang.t(request, "The chosen class is full. Please choose another class.", "Kelas yang dipilih sudah penuh. Sila pilih kelas lain.");
            }

            if (error == null) {
                try {
                    studentDAO.updateStudentAndParent(student, parent);
                    response.sendRedirect(request.getContextPath() + "/studentProfile?studentId=" + studentID + "&msg=updated");
                    return;
                } catch (Exception e) {
                    e.printStackTrace();
                    error = Lang.t(request, "The changes could not be saved. Please check the details and try again.", "Perubahan tidak dapat disimpan. Sila semak maklumat dan cuba lagi.");
                }
            }

            // Kembali ke borang dengan maklumat yang baru ditaip
            request.setAttribute("errorMessage", error);
            showEditForm(request, response, student, parent);
            return;
        } catch (NumberFormatException | NullPointerException e) {
            // studentId tidak sah: kembali ke direktori
        } catch (Exception e) {
            e.printStackTrace();
        }
        response.sendRedirect(request.getContextPath() + "/StudentDirectoryServlet");
    }

    private void showEditForm(HttpServletRequest request, HttpServletResponse response, Student student, Parent parent)
            throws Exception {
        // classID -> [nama kelas, bilangan murid]
        Map<Integer, String[]> classes = new LinkedHashMap<>();
        String sql = "SELECT c.classID, c.className, " +
                     "(SELECT COUNT(*) FROM STUDENT s WHERE s.classID = c.classID) AS pupils " +
                     "FROM CLASS c ORDER BY c.className";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                classes.put(rs.getInt("classID"), new String[] {rs.getString("className"), String.valueOf(rs.getInt("pupils"))});
            }
        }

        // Adik-beradik berkongsi rekod penjaga yang sama
        StringBuilder siblings = new StringBuilder();
        for (Student s : studentDAO.getStudentsByParentID(student.getParentID())) {
            if (s.getStudentID() != student.getStudentID()) {
                if (siblings.length() > 0) siblings.append(", ");
                siblings.append(s.getStudentName());
            }
        }

        Student saved = studentDAO.getStudentById(student.getStudentID());
        request.setAttribute("student", student);
        request.setAttribute("parent", parent);
        request.setAttribute("classes", classes);
        request.setAttribute("currentClassID", saved.getClassID());
        request.setAttribute("siblings", siblings.toString());
        request.setAttribute("activeTab", "directory");
        request.getRequestDispatcher("/editStudent.jsp").forward(request, response);
    }

    private static boolean isAdmin(HttpSession session) {
        Object role = (session == null) ? null : session.getAttribute("role");
        return role != null && "Admin".equalsIgnoreCase(role.toString());
    }

    private static String param(HttpServletRequest request, String name) {
        String value = request.getParameter(name);
        return value == null ? "" : value.trim();
    }

    private static int number(HttpServletRequest request, String name) {
        try {
            return Integer.parseInt(param(request, name));
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    private void loadClass(HttpServletRequest request, int classID) throws Exception {
        String sql = "SELECT c.className, c.academicYear, t.teacherName " +
                     "FROM CLASS c LEFT JOIN TEACHER t ON c.teacherID = t.teacherID WHERE c.classID = ?";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, classID);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    request.setAttribute("className", rs.getString("className"));
                    request.setAttribute("academicYear", rs.getInt("academicYear"));
                    request.setAttribute("classTeacher", rs.getString("teacherName"));
                }
            }
        }
    }
}
