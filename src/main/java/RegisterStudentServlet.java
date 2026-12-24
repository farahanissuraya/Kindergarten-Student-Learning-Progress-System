import bean.Parent;
import bean.Student;
import dao.ClassDAO;
import dao.ParentDAO;
import dao.StudentDAO;
import util.DatabaseConnection;
import util.Lang;

import java.io.IOException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/RegisterStudentServlet")
public class RegisterStudentServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    
    private ParentDAO parentDAO;
    private StudentDAO studentDAO;
    private ClassDAO classDAO;

    @Override
    public void init() {
        parentDAO = new ParentDAO();
        studentDAO = new StudentDAO();
        classDAO = new ClassDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setAttribute("activeTab", "directory");

        List<Parent> existingParents = new ArrayList<>();
        Map<Integer, String> parentChildrenMap = new HashMap<>();

        // Pemetaan umur (4, 5, 6) -> [classID, className, teacherName, bilangan murid]
        Map<Integer, String[]> ageCohortMap = new LinkedHashMap<>();
        ageCohortMap.put(4, new String[]{"1", "Kindergarten 4A", "Aina Mardhiah", "0"});
        ageCohortMap.put(5, new String[]{"2", "Kindergarten 5B", "Clara Davis", "0"});
        ageCohortMap.put(6, new String[]{"3", "Kindergarten 6C", "Ahmad Razak", "0"});

        try (Connection conn = DatabaseConnection.getConnection()) {
            if (conn != null) {
                String sqlParents = "SELECT parentID, parentName, parentEmail, parentPhoneNumber, parentIC, parentGender, parentAddress " +
                                    "FROM PARENT ORDER BY parentName ASC";
                try (PreparedStatement ps = conn.prepareStatement(sqlParents);
                     ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Parent p = new Parent();
                        p.setParentID(rs.getInt("parentID"));
                        p.setParentName(rs.getString("parentName"));
                        p.setParentEmail(rs.getString("parentEmail"));
                        p.setParentPhoneNumber(rs.getString("parentPhoneNumber"));
                        p.setParentIC(rs.getString("parentIC"));
                        p.setParentGender(rs.getString("parentGender"));
                        p.setParentAddress(rs.getString("parentAddress"));
                        existingParents.add(p);
                    }
                }

                String sqlStudents = "SELECT parentID, studentName FROM STUDENT ORDER BY studentID ASC";
                try (PreparedStatement ps = conn.prepareStatement(sqlStudents);
                     ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        int pid = rs.getInt("parentID");
                        String sName = rs.getString("studentName");
                        if (sName != null && !sName.isBlank()) {
                            String current = parentChildrenMap.get(pid);
                            parentChildrenMap.put(pid, (current == null) ? sName : current + ", " + sName);
                        }
                    }
                }

                // Tarik maklumat kelas & guru sebenar dari Oracle DB
                String sqlClasses = "SELECT c.classID, c.className, t.teacherName, " +
                                    "(SELECT COUNT(*) FROM STUDENT s WHERE s.classID = c.classID) AS pupils " +
                                    "FROM CLASS c " +
                                    "LEFT JOIN TEACHER t ON c.teacherID = t.teacherID " +
                                    "ORDER BY c.classID ASC";
                try (PreparedStatement ps = conn.prepareStatement(sqlClasses);
                     ResultSet rs = ps.executeQuery()) {
                    Map<Integer, Boolean> ageHasSpace = new HashMap<>();   // umur -> sudah jumpa kelas yang ada tempat
                    while (rs.next()) {
                        int cid = rs.getInt("classID");
                        String cname = rs.getString("className");
                        String tname = rs.getString("teacherName");
                        if (tname == null || tname.isBlank()) tname = Lang.t(request, "Not Assigned", "Belum Ditetapkan");

                        int mappedAge = 0;
                        if (cname != null && cname.contains("4")) mappedAge = 4;
                        else if (cname != null && cname.contains("5")) mappedAge = 5;
                        else if (cname != null && cname.contains("6")) mappedAge = 6;
                        else if (cid == 1) mappedAge = 4;
                        else if (cid == 2) mappedAge = 5;
                        else if (cid == 3) mappedAge = 6;

                        if (mappedAge > 0 && cname != null) {
                            // Jika ada beberapa kelas untuk umur yang sama, guna kelas pertama yang belum penuh
                            if (!ageHasSpace.getOrDefault(mappedAge, false)) {
                                int pupils = rs.getInt("pupils");
                                ageCohortMap.put(mappedAge, new String[]{String.valueOf(cid), cname, tname, String.valueOf(pupils)});
                                ageHasSpace.put(mappedAge, pupils < ClassDAO.MAX_STUDENTS);
                            }
                        }
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        request.setAttribute("existingParents", existingParents);
        request.setAttribute("parentChildrenMap", parentChildrenMap);
        request.setAttribute("ageCohortMap", ageCohortMap);
        request.getRequestDispatcher("registerStudent.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        try {
            // Semak had kelas DAHULU, supaya data penjaga tidak tersimpan jika kelas sudah penuh
            String studentAgeStr = request.getParameter("studentAge");
            String studentClass = request.getParameter("studentClass");
            String studentClassIdStr = request.getParameter("studentClassId");
            int age = (studentAgeStr != null && !studentAgeStr.isEmpty()) ? Integer.parseInt(studentAgeStr.trim()) : 5;
            int classId = 0;
            if (studentClassIdStr != null && !studentClassIdStr.trim().isEmpty()) {
                try {
                    classId = Integer.parseInt(studentClassIdStr.trim());
                } catch (NumberFormatException ignored) {}
            }
            if (classId <= 0) {
                classId = resolveClassId(studentClass, age);
            }

            if (classDAO.isFull(classId)) {
                request.setAttribute("errorMessage", Lang.t(request, "This class is full (", "Kelas ini sudah penuh (") + ClassDAO.MAX_STUDENTS +
                        Lang.t(request, " students). The student has not been registered. Please choose another age or ask the admin to add a new class.", " murid). Murid belum didaftarkan. Sila pilih umur lain atau minta admin tambah kelas baharu."));
                doGet(request, response);
                return;
            }

            String existingParentIdStr = request.getParameter("existingParentId");
            int targetParentId = 0;
            boolean proceedToAddStudent = false;

            if (existingParentIdStr != null && !existingParentIdStr.trim().isEmpty()) {
                try {
                    targetParentId = Integer.parseInt(existingParentIdStr.trim());
                } catch (NumberFormatException ignored) {}
            }

            if (targetParentId > 0) {
                proceedToAddStudent = true;
            } else {
                // 1. Cipta penjaga baharu jika tiada dalam rekod
                String parentName = request.getParameter("parentName");
                String parentEmail = request.getParameter("parentEmail");
                String parentPhone = request.getParameter("parentPhone");
                String parentIC = request.getParameter("parentIc");
                String parentGender = request.getParameter("parentGender");
                String parentAddress = request.getParameter("parentAddress");
                String parentPassword = "keedflix123";

                targetParentId = getNextId("PARENT", "parentID");

                Parent parent = new Parent();
                parent.setParentID(targetParentId);
                parent.setParentName(parentName);
                parent.setParentEmail(parentEmail);
                parent.setParentPhoneNumber(parentPhone);
                parent.setParentPassword(parentPassword);
                parent.setParentIC(parentIC);
                parent.setParentGender(parentGender);
                parent.setParentAddress(parentAddress);

                proceedToAddStudent = parentDAO.addParent(parent);
            }

            if (proceedToAddStudent) {
                // 2. Simpan data murid baharu di bawah parentID & classID yang sepadan
                String studentName = request.getParameter("studentName");
                String studentIC = request.getParameter("studentIc");
                String studentGender = request.getParameter("studentGender");

                int newStudentId = getNextId("STUDENT", "studentID");

                Student student = new Student();
                student.setStudentID(newStudentId);
                student.setStudentName(studentName);
                student.setStudentAge(age);
                student.setClassID(classId);
                student.setParentID(targetParentId);
                student.setStudentIC(studentIC);
                student.setStudentGender(studentGender);

                studentDAO.addStudent(student);
            }

            response.sendRedirect("StudentDirectoryServlet?tab=directory&success=true");

        } catch (Exception e) {
            e.printStackTrace();
            response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, Lang.t(request, "Could not register the student and parent.", "Gagal mendaftar murid dan penjaga."));
        }
    }

    private int resolveClassId(String className, int age) {
        if (className != null && !className.trim().isEmpty()) {
            String sql = "SELECT classID FROM CLASS WHERE LOWER(className) = LOWER(?)";
            try (Connection conn = DatabaseConnection.getConnection();
                 PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, className.trim());
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        return rs.getInt("classID");
                    }
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
        }

        if (age == 4) return 1;
        if (age == 5) return 2;
        if (age == 6) return 3;
        return 2;
    }

    private int getNextId(String tableName, String columnName) {
        int nextId = 1;
        String sql = "SELECT NVL(MAX(" + columnName + "), 0) + 1 FROM " + tableName;
        try (Connection conn = DatabaseConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            if (rs.next()) {
                nextId = rs.getInt(1);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return nextId;
    }
}