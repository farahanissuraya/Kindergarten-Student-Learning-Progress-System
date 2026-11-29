import bean.Parent;
import bean.Student;
import dao.LearningProgressDAO;
import dao.ParentDAO;
import dao.StudentDAO;
import util.DatabaseConnection;

import java.io.IOException;
import java.io.PrintWriter;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet("/StudentDirectoryServlet")
public class StudentDirectoryServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private StudentDAO studentDAO;
    private ParentDAO parentDAO;
    private LearningProgressDAO progressDAO;

    @Override
    public void init() {
        studentDAO = new StudentDAO();
        parentDAO = new ParentDAO();
        progressDAO = new LearningProgressDAO();
    }

    private Map<Integer, String> fetchClassMap() {
        Map<Integer, String> map = new LinkedHashMap<>();
        String sql = "SELECT classID, className FROM CLASS ORDER BY classID ASC";
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                map.put(rs.getInt("classID"), rs.getString("className"));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        if (map.isEmpty()) {
            map.put(1, "Kindergarten 3B");
        }
        return map;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        try {
            String searchQuery = request.getParameter("searchQuery");
            String classFilter = request.getParameter("classFilter");

            List<Student> allStudents = studentDAO.getAllStudents();
            Map<Integer, Parent> parentMap = parentDAO.getAllParentsMap();
            Map<Integer, Double> progressMap = progressDAO.getAvgProgressMap();
            Map<Integer, String> classMap = fetchClassMap();
            int totalLogs = progressDAO.getTotalLogsCount();

            List<Student> filteredStudents = new ArrayList<>();
            for (Student s : allStudents) {
                String clsName = classMap.getOrDefault(s.getClassID(), "Kindergarten 3B");

                boolean matchesSearch = (searchQuery == null || searchQuery.trim().isEmpty()) ||
                        (s.getStudentName() != null && s.getStudentName().toLowerCase().contains(searchQuery.toLowerCase().trim())) ||
                        (s.getStudentIC() != null && s.getStudentIC().contains(searchQuery.trim())) ||
                        (clsName != null && clsName.toLowerCase().contains(searchQuery.toLowerCase().trim()));

                boolean matchesClass = (classFilter == null || classFilter.trim().isEmpty() || "All".equalsIgnoreCase(classFilter.trim())) ||
                        (clsName != null && clsName.equalsIgnoreCase(classFilter.trim())) ||
                        String.valueOf(s.getClassID()).equals(classFilter.trim());

                if (matchesSearch && matchesClass) {
                    filteredStudents.add(s);
                }
            }

            double totalProgressSum = 0;
            int countWithProgress = 0;

            for (Student s : allStudents) {
                Double avg = progressMap.get(s.getStudentID());
                if (avg != null && avg > 0) {
                    totalProgressSum += avg;
                    countWithProgress++;
                }
            }

            double cohortAvgProgress = (countWithProgress == 0)
                    ? 0.0
                    : Math.round((totalProgressSum / countWithProgress) * 10.0) / 10.0;

            request.setAttribute("studentList", filteredStudents);
            request.setAttribute("parentMap", parentMap);
            request.setAttribute("progressMap", progressMap);
            request.setAttribute("classMap", classMap);

            request.setAttribute("totalStudentsCount", allStudents.size());
            request.setAttribute("filteredCount", filteredStudents.size());
            request.setAttribute("totalLogsCount", totalLogs);
            request.setAttribute("cohortAvgProgress", cohortAvgProgress);

            request.setAttribute("searchQuery", searchQuery);
            request.setAttribute("classFilter", classFilter);
            request.setAttribute("activeTab", "directory");

            request.getRequestDispatcher("studentDirectory.jsp").forward(request, response);

        } catch (Exception e) {
            e.printStackTrace();

            response.setContentType("text/html;charset=UTF-8");
            PrintWriter out = response.getWriter();
            out.println("<div style='background:#FFE3E3; padding:20px; border:3px solid #FF6B6B; border-radius:12px; margin:20px; font-family:sans-serif;'>");
            out.println("<h2 style='color:#D10000; margin-top:0;'>Ralat Sistem Dikesan (StudentDirectoryServlet)!</h2>");
            out.println("<h3>Mesej Ralat: " + e.getMessage() + "</h3>");
            out.println("<pre style='background:#FFF; padding:12px; border:1px solid #CCC; overflow-x:auto;'>");
            e.printStackTrace(out);
            out.println("</pre>");
            out.println("</div>");
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String action = request.getParameter("action");

        try {
            if ("delete".equals(action)) {
                int studentId = Integer.parseInt(request.getParameter("studentID"));
                studentDAO.deleteStudent(studentId);
                response.sendRedirect(request.getContextPath() + "/StudentDirectoryServlet");
                return;
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        doGet(request, response);
    }
}