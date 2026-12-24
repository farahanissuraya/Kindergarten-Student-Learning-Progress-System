import bean.Parent;
import bean.Student;
import dao.LearningProgressDAO;
import dao.ParentDAO;
import dao.StudentDAO;
import util.DatabaseConnection;
import util.Lang;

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

    private void loadClassDetails(HttpServletRequest request,
                                  Map<Integer, String> classMap,
                                  Map<Integer, String> classTeacherMap,
                                  Map<Integer, Integer> classAgeMap,
                                  List<Student> allStudents) {
        String sql = "SELECT c.classID, c.className, t.teacherName " +
                     "FROM CLASS c " +
                     "LEFT JOIN TEACHER t ON c.teacherID = t.teacherID " +
                     "ORDER BY c.classID ASC";

        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                int cid = rs.getInt("classID");
                String cname = rs.getString("className");
                String tname = rs.getString("teacherName");

                classMap.put(cid, cname != null ? cname : Lang.t(request, "Class ", "Kelas ") + cid);
                classTeacherMap.put(cid, (tname != null && !tname.trim().isEmpty()) ? tname : Lang.t(request, "Not Assigned", "Belum Ditetapkan"));

                // Padankan umur kohort berdasarkan murid dalam kelas atau nama kelas (4A -> 4, 5B -> 5, 6C -> 6)
                int cohortAge = 0;
                for (Student s : allStudents) {
                    if (s.getClassID() == cid && s.getStudentAge() != null && s.getStudentAge() > 0) {
                        cohortAge = s.getStudentAge();
                        break;
                    }
                }
                if (cohortAge == 0 && cname != null) {
                    if (cname.contains("4")) cohortAge = 4;
                    else if (cname.contains("5")) cohortAge = 5;
                    else if (cname.contains("6")) cohortAge = 6;
                }
                if (cohortAge > 0) {
                    classAgeMap.put(cid, cohortAge);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        if (classMap.isEmpty()) {
            classMap.put(1, "Kindergarten 4A");
            classTeacherMap.put(1, "Aina Mardhiah");
            classAgeMap.put(1, 4);
        }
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

            Map<Integer, String> classMap = new LinkedHashMap<>();
            Map<Integer, String> classTeacherMap = new LinkedHashMap<>();
            Map<Integer, Integer> classAgeMap = new LinkedHashMap<>();
            loadClassDetails(request, classMap, classTeacherMap, classAgeMap, allStudents);

            int totalLogs = progressDAO.getTotalLogsCount();

            List<Student> filteredStudents = new ArrayList<>();
            for (Student s : allStudents) {
                String clsName = classMap.getOrDefault(s.getClassID(), "Kindergarten 5B");
                String tchrName = classTeacherMap.getOrDefault(s.getClassID(), "");

                boolean matchesSearch = (searchQuery == null || searchQuery.trim().isEmpty()) ||
                        (s.getStudentName() != null && s.getStudentName().toLowerCase().contains(searchQuery.toLowerCase().trim())) ||
                        (s.getStudentIC() != null && s.getStudentIC().contains(searchQuery.trim())) ||
                        (clsName != null && clsName.toLowerCase().contains(searchQuery.toLowerCase().trim())) ||
                        (tchrName != null && tchrName.toLowerCase().contains(searchQuery.toLowerCase().trim()));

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
            request.setAttribute("classTeacherMap", classTeacherMap);
            request.setAttribute("classAgeMap", classAgeMap);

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
            out.println("<h2 style='color:#D10000; margin-top:0;'>" + Lang.t(request, "System Error", "Ralat Sistem Dikesan") + " (StudentDirectoryServlet)!</h2>");
            out.println("<h3>" + Lang.t(request, "Error message: ", "Mesej Ralat: ") + e.getMessage() + "</h3>");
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