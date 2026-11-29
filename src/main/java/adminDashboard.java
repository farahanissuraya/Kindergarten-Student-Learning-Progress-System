import bean.Teacher;
import dao.AdminDAO;
import dao.ParentDAO;
import dao.TeacherDAO;
import dao.StudentDAO;
import dao.NewsDAO;

import java.io.IOException;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebServlet("/adminDashboard")
public class adminDashboard extends HttpServlet {
    private static final long serialVersionUID = 1L;
    
    private AdminDAO adminDAO;
    private TeacherDAO teacherDAO;
    private ParentDAO parentDAO;
    private StudentDAO studentDAO;
    private NewsDAO newsDAO;

    @Override
    public void init() throws ServletException {
        adminDAO = new AdminDAO();
        teacherDAO = new TeacherDAO();
        parentDAO = new ParentDAO();
        studentDAO = new StudentDAO();
        newsDAO = new NewsDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        HttpSession session = request.getSession();
        
        Teacher loggedInTeacher = (Teacher) session.getAttribute("user");
        String role = (String) session.getAttribute("role");

        if (loggedInTeacher == null && role == null) {
            response.sendRedirect("login.jsp");
            return;
        }

        try {
            int totalAdmins = adminDAO.getAllAdmins().size();
            int totalTeachers = teacherDAO.getTeacherCount();
            int totalParents = parentDAO.getParentCount();
            
            int totalAccounts = totalTeachers + totalParents;

            int totalStudents = studentDAO.getStudentCount();
            int totalNews = newsDAO.getNewsCount();

            request.setAttribute("totalAdmins", totalAdmins);
            request.setAttribute("totalAccounts", totalAccounts);
            request.setAttribute("totalTeachers", totalTeachers);
            request.setAttribute("totalParents", totalParents);
            request.setAttribute("totalStudents", totalStudents);
            request.setAttribute("totalNews", totalNews);
            
            String tab = request.getParameter("tab");
            request.setAttribute("activeTab", (tab != null && !tab.isBlank()) ? tab : "overview");

            request.getRequestDispatcher("adminDashboard.jsp").forward(request, response);

        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "Gagal memuatkan data dashboard: " + e.getMessage());
            request.getRequestDispatcher("error.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        doGet(request, response);
    }
}