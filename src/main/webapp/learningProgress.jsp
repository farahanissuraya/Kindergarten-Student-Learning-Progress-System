<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="bean.Student"%>
<%@ page import="bean.Parent"%>
<%@ page import="bean.LearningProgress"%>
<%@ page import="dao.LearningProgressDAO"%>
<%@ page import="util.DatabaseConnection"%>
<%@ page import="util.IconUtil"%>
<%@ page import="java.sql.*"%>
<%@ page import="java.util.*"%>
<%@ page import="java.time.*"%>
<%@ page import="java.time.format.DateTimeFormatter"%>
<%@ page import="java.time.temporal.TemporalAdjusters"%>
<%@ page import="java.net.URLEncoder"%>

<%
    // 1. Semak Role & Maklumat Pengguna daripada Session
    String currentRole = "Teacher";
    if (session.getAttribute("role") != null) {
        currentRole = session.getAttribute("role").toString();
    } else if (session.getAttribute("userRole") != null) {
        currentRole = session.getAttribute("userRole").toString();
    }
    boolean isParent = "Parent".equalsIgnoreCase(currentRole);
    boolean isAdmin = "Admin".equalsIgnoreCase(currentRole);
    boolean isTeacher = !isParent && !isAdmin;

    Integer loggedParentId = null;
    Integer loggedTeacherId = null;
    String loggedUserName = (String) session.getAttribute("userName");
    String loggedUserEmail = (String) session.getAttribute("userEmail");
    Object userObj = session.getAttribute("user");

    if (userObj instanceof Parent) {
        Parent p = (Parent) userObj;
        loggedParentId = p.getParentID();
        if (loggedUserName == null) loggedUserName = p.getParentName();
    }
    if (loggedParentId == null && session.getAttribute("parentID") != null) {
        loggedParentId = Integer.parseInt(session.getAttribute("parentID").toString());
    }
    if (loggedParentId == null && session.getAttribute("parentId") != null) {
        loggedParentId = Integer.parseInt(session.getAttribute("parentId").toString());
    }

    if (session.getAttribute("teacherID") != null) {
        loggedTeacherId = Integer.parseInt(session.getAttribute("teacherID").toString());
    } else if (session.getAttribute("teacherId") != null) {
        loggedTeacherId = Integer.parseInt(session.getAttribute("teacherId").toString());
    } else if (session.getAttribute("userID") != null) {
        loggedTeacherId = Integer.parseInt(session.getAttribute("userID").toString());
    } else if (session.getAttribute("userId") != null) {
        loggedTeacherId = Integer.parseInt(session.getAttribute("userId").toString());
    }

    // Semak parameter classId & studentId dari URL
    int reqClassId = -1;
    String paramCid = request.getParameter("classId");
    if (paramCid == null || paramCid.isEmpty()) paramCid = request.getParameter("classID");
    if (paramCid != null && !paramCid.isEmpty()) {
        try { reqClassId = Integer.parseInt(paramCid); } catch (Exception ignored) {}
    }

    int reqStudentId = -1;
    String paramSid = request.getParameter("studentId");
    if (paramSid == null || paramSid.isEmpty()) paramSid = request.getParameter("studentID");
    if (paramSid != null && !paramSid.isEmpty()) {
        try { reqStudentId = Integer.parseInt(paramSid); } catch (Exception ignored) {}
    }

    Student activeStudent = null;
    List<Student> allAccessibleStudents = new ArrayList<>();
    Map<Integer, String> studentClassNames = new LinkedHashMap<>();
    Map<Integer, String> classOptionsMap = new LinkedHashMap<>();
    String teacherDisplayName = (loggedUserName != null && !loggedUserName.trim().isEmpty()) ? loggedUserName.trim() : Lang.t(request, "Class Teacher", "Guru Kelas");

    // 2. Tarik senarai kelas & murid dari Oracle DB
    try (Connection conn = DatabaseConnection.getConnection()) {
        if (conn != null) {
            if (isParent && loggedParentId == null && loggedUserName != null) {
                try (PreparedStatement psP = conn.prepareStatement(
                        "SELECT parentID FROM PARENT WHERE LOWER(parentName) LIKE LOWER(?)")) {
                    psP.setString(1, "%" + loggedUserName.trim() + "%");
                    try (ResultSet rsP = psP.executeQuery()) {
                        if (rsP.next()) loggedParentId = rsP.getInt("parentID");
                    }
                }
            }

            if (isTeacher && loggedTeacherId == null) {
                if (loggedUserEmail != null && !loggedUserEmail.trim().isEmpty()) {
                    try (PreparedStatement psT = conn.prepareStatement(
                            "SELECT teacherID, teacherName FROM TEACHER WHERE LOWER(teacherEmail) = LOWER(?)")) {
                        psT.setString(1, loggedUserEmail.trim());
                        try (ResultSet rsT = psT.executeQuery()) {
                            if (rsT.next()) {
                                loggedTeacherId = rsT.getInt("teacherID");
                                teacherDisplayName = rsT.getString("teacherName");
                            }
                        }
                    }
                }
                if (loggedTeacherId == null && loggedUserName != null && !loggedUserName.trim().isEmpty()) {
                    try (PreparedStatement psT = conn.prepareStatement(
                            "SELECT teacherID, teacherName FROM TEACHER WHERE LOWER(teacherName) LIKE LOWER(?)")) {
                        psT.setString(1, "%" + loggedUserName.trim() + "%");
                        try (ResultSet rsT = psT.executeQuery()) {
                            if (rsT.next()) {
                                loggedTeacherId = rsT.getInt("teacherID");
                                teacherDisplayName = rsT.getString("teacherName");
                            }
                        }
                    }
                }
            } else if (isTeacher && loggedTeacherId != null) {
                try (PreparedStatement psT = conn.prepareStatement(
                        "SELECT teacherName FROM TEACHER WHERE teacherID = ?")) {
                    psT.setInt(1, loggedTeacherId);
                    try (ResultSet rsT = psT.executeQuery()) {
                        if (rsT.next() && rsT.getString("teacherName") != null) {
                            teacherDisplayName = rsT.getString("teacherName");
                        }
                    }
                }
            }

            // Tarik pilihan kelas mengikut role
            if (isTeacher && loggedTeacherId != null) {
                try (PreparedStatement psC = conn.prepareStatement(
                        "SELECT classID, className FROM CLASS WHERE teacherID = ? ORDER BY classID ASC")) {
                    psC.setInt(1, loggedTeacherId);
                    try (ResultSet rsC = psC.executeQuery()) {
                        while (rsC.next()) {
                            classOptionsMap.put(rsC.getInt("classID"), rsC.getString("className"));
                        }
                    }
                }
            } else if (isParent && loggedParentId != null) {
                try (PreparedStatement psC = conn.prepareStatement(
                        "SELECT DISTINCT c.classID, c.className FROM CLASS c INNER JOIN STUDENT s ON s.classID = c.classID WHERE s.parentID = ? ORDER BY c.classID ASC")) {
                    psC.setInt(1, loggedParentId);
                    try (ResultSet rsC = psC.executeQuery()) {
                        while (rsC.next()) {
                            classOptionsMap.put(rsC.getInt("classID"), rsC.getString("className"));
                        }
                    }
                }
            } else {
                try (PreparedStatement psC = conn.prepareStatement(
                        "SELECT classID, className FROM CLASS ORDER BY classID ASC");
                     ResultSet rsC = psC.executeQuery()) {
                    while (rsC.next()) {
                        classOptionsMap.put(rsC.getInt("classID"), rsC.getString("className"));
                    }
                }
            }

            // Tarik semua murid yang dibenarkan untuk role ini
            String sql;
            if (isParent && loggedParentId != null) {
                sql = "SELECT s.studentID, s.studentName, s.studentAge, s.parentID, s.classID, c.className " +
                      "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                      "WHERE s.parentID = ? ORDER BY c.classID ASC, s.studentID ASC";
            } else if (isTeacher && loggedTeacherId != null) {
                sql = "SELECT s.studentID, s.studentName, s.studentAge, s.parentID, s.classID, c.className " +
                      "FROM STUDENT s INNER JOIN CLASS c ON s.classID = c.classID " +
                      "WHERE c.teacherID = ? ORDER BY c.classID ASC, s.studentID ASC";
            } else {
                sql = "SELECT s.studentID, s.studentName, s.studentAge, s.parentID, s.classID, c.className " +
                      "FROM STUDENT s LEFT JOIN CLASS c ON s.classID = c.classID " +
                      "ORDER BY NVL(c.classID, 999) ASC, s.studentID ASC";
            }

            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                if (isParent && loggedParentId != null) {
                    ps.setInt(1, loggedParentId);
                } else if (isTeacher && loggedTeacherId != null) {
                    ps.setInt(1, loggedTeacherId);
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Student st = new Student();
                        int sid = rs.getInt("studentID");
                        st.setStudentID(sid);
                        st.setStudentName(rs.getString("studentName"));
                        st.setStudentAge(rs.getInt("studentAge"));
                        st.setParentID(rs.getInt("parentID"));
                        st.setClassID(rs.getInt("classID"));

                        String clsName = rs.getString("className");
                        String resolvedClass = (clsName != null && !clsName.trim().isEmpty())
                                ? clsName.trim() : "Kindergarten 5B";
                        studentClassNames.put(sid, resolvedClass);
                        allAccessibleStudents.add(st);
                    }
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }

    // Fallback jika DB kosong
    if (allAccessibleStudents.isEmpty()) {
        Student dummy = new Student();
        dummy.setStudentID(301);
        dummy.setStudentName("Leo Vance");
        dummy.setStudentAge(5);
        dummy.setClassID(2);
        studentClassNames.put(dummy.getStudentID(), "Kindergarten 5B");
        allAccessibleStudents.add(dummy);
        if (classOptionsMap.isEmpty()) {
            classOptionsMap.put(2, "Kindergarten 5B");
        }
    }

    // Tentukan kelas aktif (selectedClassId)
    int selectedClassId = reqClassId;
    if (selectedClassId == -1 && reqStudentId != -1) {
        for (Student st : allAccessibleStudents) {
            if (st.getStudentID() == reqStudentId) {
                selectedClassId = st.getClassID();
                break;
            }
        }
    }
    if (selectedClassId == -1 || !classOptionsMap.containsKey(selectedClassId)) {
        if (!classOptionsMap.isEmpty()) {
            selectedClassId = classOptionsMap.keySet().iterator().next();
        } else {
            selectedClassId = allAccessibleStudents.get(0).getClassID();
        }
    }

    // Tapis senarai murid mengikut kelas yang dipilih (dropdownStudents)
    List<Student> dropdownStudents = new ArrayList<>();
    for (Student st : allAccessibleStudents) {
        if (st.getClassID() == selectedClassId) {
            dropdownStudents.add(st);
        }
    }
    if (dropdownStudents.isEmpty()) {
        dropdownStudents.addAll(allAccessibleStudents);
    }

    // Tentukan murid aktif dalam kelas yang dipilih
    if (reqStudentId != -1) {
        for (Student st : dropdownStudents) {
            if (st.getStudentID() == reqStudentId) {
                activeStudent = st;
                break;
            }
        }
    }
    if (activeStudent == null) {
        activeStudent = dropdownStudents.get(0);
    }

    String activeClassName = classOptionsMap.getOrDefault(
            selectedClassId,
            studentClassNames.getOrDefault(activeStudent.getStudentID(), "Kindergarten 5B")
    );

    // 3. Tarik rekod pentaksiran sebenar dari Oracle dan himpunkan mengikut tarikh
    LearningProgressDAO lpDao = new LearningProgressDAO();
    List<LearningProgress> studentProgressList = new ArrayList<>();
    try {
        studentProgressList = lpDao.getProgressByStudentId(activeStudent.getStudentID());
    } catch (Exception e) {
        e.printStackTrace();
    }

    Map<String, List<LearningProgress>> groupedReports = new LinkedHashMap<>();
    for (LearningProgress lp : studentProgressList) {
        String dKey = (lp.getProgressDate() != null && !lp.getProgressDate().trim().isEmpty())
                      ? lp.getProgressDate().trim() : Lang.t(request, "No Date", "Tanpa Tarikh");
        if (dKey.length() > 10 && (dKey.charAt(10) == ' ' || dKey.charAt(10) == 'T')) {
            dKey = dKey.substring(0, 10);
        }
        groupedReports.computeIfAbsent(dKey, k -> new ArrayList<>()).add(lp);
    }

    List<String> allDates = new ArrayList<>(groupedReports.keySet());

    // 4. Semak rekod minggu semasa (Isnin - Ahad) bagi SELURUH KELAS & murid aktif
    String[] monthNames = Lang.months(request);
    String[] dayNames = Lang.days(request);
    String skala = Lang.t(request, "Scale", "Skala");
    DateTimeFormatter dmyFormatter = DateTimeFormatter.ofPattern("dd-MM-yyyy");
    DateTimeFormatter[] supportedParsers = new DateTimeFormatter[] {
        DateTimeFormatter.ofPattern("yyyy-MM-dd"),
        DateTimeFormatter.ofPattern("dd-MM-yyyy"),
        DateTimeFormatter.ofPattern("dd/MM/yyyy"),
        DateTimeFormatter.ofPattern("yyyy/MM/dd")
    };

    LocalDate today = LocalDate.now();
    LocalDate weekStart = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
    LocalDate weekEnd   = today.with(TemporalAdjusters.nextOrSame(DayOfWeek.SUNDAY));   // untuk carian rekod
    LocalDate weekFriday = weekStart.plusDays(4);                                       // untuk paparan: hari bekerja

    String weekRangeMalay = weekStart.getDayOfMonth() + " " + monthNames[weekStart.getMonthValue() - 1] + " " + weekStart.getYear()
                          + " – "
                          + weekFriday.getDayOfMonth() + " " + monthNames[weekFriday.getMonthValue() - 1] + " " + weekFriday.getYear();

    // Semakan peringkat KELAS (mewakili seluruh kelas di penjuru kanan atas)
    String classWeeklyExistingDisplay = "";
    int classAssessedPupilsCount = 0;

    if (isTeacher) {
        try (Connection conn = DatabaseConnection.getConnection()) {
            if (conn != null) {
                String sqlClassWeek =
                    "SELECT COUNT(DISTINCT lp.studentID) AS assessedCnt, MAX(lp.progressDate) AS latestDate " +
                    "FROM LEARNINGPROGRESS lp " +
                    "INNER JOIN STUDENT s ON lp.studentID = s.studentID " +
                    "WHERE s.classID = ? AND lp.progressDate BETWEEN ? AND ?";
                try (PreparedStatement psCw = conn.prepareStatement(sqlClassWeek)) {
                    psCw.setInt(1, selectedClassId);
                    psCw.setDate(2, java.sql.Date.valueOf(weekStart));
                    psCw.setDate(3, java.sql.Date.valueOf(weekEnd));
                    try (ResultSet rsCw = psCw.executeQuery()) {
                        if (rsCw.next()) {
                            classAssessedPupilsCount = rsCw.getInt("assessedCnt");
                            java.sql.Date d = rsCw.getDate("latestDate");
                            if (d != null) {
                                classWeeklyExistingDisplay = d.toLocalDate().format(dmyFormatter);
                            }
                        }
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // Semakan peringkat MURID AKTIF (untuk modal & pautan edit rekod minggu ini)
    String weeklyExistingDate = null;
    String weeklyExistingDisplay = "";
    String weeklyExistingMalay = "";
    String weeklyExistingDay = "";

    for (String dStr : allDates) {
        if (dStr == null) continue;
        String cleanDate = dStr.trim();
        if (cleanDate.length() > 10 && (cleanDate.charAt(10) == ' ' || cleanDate.charAt(10) == 'T')) {
            cleanDate = cleanDate.substring(0, 10);
        }

        LocalDate parsed = null;
        for (DateTimeFormatter fmt : supportedParsers) {
            try {
                parsed = LocalDate.parse(cleanDate, fmt);
                break;
            } catch (Exception ignored) {}
        }

        if (parsed != null && !parsed.isBefore(weekStart) && !parsed.isAfter(weekEnd)) {
            weeklyExistingDate = cleanDate;
            weeklyExistingDisplay = parsed.format(dmyFormatter);
            weeklyExistingMalay = parsed.getDayOfMonth() + " " + monthNames[parsed.getMonthValue() - 1] + " " + parsed.getYear();
            weeklyExistingDay = dayNames[parsed.getDayOfWeek().getValue()];
            break;
        }
    }

    boolean hasClassWeeklyRecord = (classAssessedPupilsCount > 0 || weeklyExistingDate != null);
    String topBadgeDateDisplay = !classWeeklyExistingDisplay.isEmpty() ? classWeeklyExistingDisplay : weeklyExistingDisplay;
    boolean hasStudentWeeklyRecord = (weeklyExistingDate != null);
    String createProgressClassUrl = request.getContextPath() + "/createProgress.jsp?className=" +
            URLEncoder.encode(activeClassName, "UTF-8") + "&studentId=" + activeStudent.getStudentID();
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Learning Progress", "Kemajuan Pembelajaran") %> - Keedflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/learningProgress.css?v=5">
</head>
<body>

<div class="app-layout">
    <aside class="app-sidebar-wrapper">
        <% request.setAttribute("activeTab", "progress"); %>
        <jsp:include page="sidebar.jsp" />
    </aside>

    <main class="app-main-wrapper">
        <div class="app-header-wrapper">
            <jsp:include page="header.jsp" />
        </div>

        <div class="app-content-body">
            <div class="nb-container">

                <!-- KAD 1: PILIHAN KELAS & MURID -->
                <div class="selector-card">
                    <div class="selector-header">
                        <div class="selector-title-wrap">
                            <div class="selector-icon-box">
                                <%= IconUtil.icon("Users", "icon-md") %>
                            </div>
                            <div class="selector-title-text">
                                <h2 class="selector-heading">
                                    <%= isParent ? Lang.t(request, "Choose Child", "Pilihan Anak") : Lang.t(request, "Choose Class &amp; Student", "Pilihan Kelas &amp; Murid") %>
                                </h2>
                                <p class="selector-sub">
                                    <%= isParent
                                        ? Lang.t(request, "Select your child to view the progress reports.", "Pilih nama anak berdaftar untuk melihat laporan perkembangan.")
                                        : Lang.t(request, "Select a class and a student to view or record progress.", "Pilih kelas dan murid untuk melihat atau merekod perkembangan.") %>
                                </p>
                            </div>
                        </div>

                        <!-- PENJURU KANAN ATAS: STATUS REKOD MINGGU & BUTANG REKOD BARU -->
                        <% if (isTeacher) { %>
                            <div class="selector-top-actions">
                                <% if (hasClassWeeklyRecord) { %>
                                    <div class="weekly-status-pill" title="<%= classAssessedPupilsCount %> <%= Lang.t(request, "of", "daripada") %> <%= dropdownStudents.size() %> <%= Lang.t(request, "students assessed this week", "murid telah dinilai minggu ini") %>">
                                        <%= IconUtil.icon("CalendarCheck", "icon-xs") %>
                                        <span><%= Lang.t(request, "Done", "Diisi") %> (<%= topBadgeDateDisplay %>)</span>
                                    </div>

                                    <% if (hasStudentWeeklyRecord) { %>
                                        <button type="button"
                                                onclick="openWeeklyLimitModal()"
                                                class="nb-btn nb-btn-yellow selector-create-btn">
                                            <%= IconUtil.icon("Plus", "icon-sm") %>
                                            <span><%= Lang.t(request, "Record Progress", "Rekod Kemajuan") %></span>
                                        </button>
                                    <% } else { %>
                                        <a href="<%= createProgressClassUrl %>"
                                           class="nb-btn nb-btn-yellow selector-create-btn">
                                            <%= IconUtil.icon("Plus", "icon-sm") %>
                                            <span><%= Lang.t(request, "Record Progress", "Rekod Kemajuan") %></span>
                                        </a>
                                    <% } %>
                                <% } else { %>
                                    <a href="<%= createProgressClassUrl %>"
                                       class="nb-btn nb-btn-yellow selector-create-btn">
                                        <%= IconUtil.icon("Plus", "icon-sm") %>
                                        <span><%= Lang.t(request, "Record Progress", "Rekod Kemajuan") %></span>
                                    </a>
                                <% } %>
                            </div>
                        <% } %>
                    </div>

                    <hr class="selector-divider">

                    <!-- BORANG PILIHAN KELAS & MURID -->
                    <form id="selectorForm" action="${pageContext.request.contextPath}/ProgressServlet" method="GET"
                          class="selector-grid <%= isParent ? "single-col" : "" %>">

                        <% if (!isParent) { %>
                            <!-- DROPDOWN 1: PILIH KELAS -->
                            <div class="selector-box">
                                <div class="box-icon purple">
                                    <%= IconUtil.icon("BookOpen", "icon-md") %>
                                </div>
                                <div class="box-content">
                                    <label for="classSelect" class="lbl-purple">
                                        <%= isTeacher ? Lang.t(request, "CLASS", "KELAS") : Lang.t(request, "CHOOSE CLASS", "PILIH KELAS") %>
                                    </label>
                                    <div class="select-wrap">
                                        <select id="classSelect" name="classId" class="neo-select" onchange="handleClassChange()">
                                            <% for (Map.Entry<Integer, String> cEntry : classOptionsMap.entrySet()) {
                                                int cid = cEntry.getKey();
                                                String cname = cEntry.getValue();
                                            %>
                                                <option value="<%= cid %>" <%= (cid == selectedClassId) ? "selected" : "" %>>
                                                    <%= cname %>
                                                </option>
                                            <% } %>
                                        </select>
                                    </div>
                                    <div style="margin-top: 8px; display: flex; gap: 6px; flex-wrap: wrap;">
                                        <% if (isTeacher) { %>
                                            <span class="sel-badge sel-badge-purple" style="display: inline-block;">
                                                <%= Lang.t(request, "TEACHER:", "GURU:") %> <%= teacherDisplayName.toUpperCase() %>
                                            </span>
                                            <span class="sel-badge sel-badge-mint" style="display: inline-block;">
                                                <%= classAssessedPupilsCount %>/<%= dropdownStudents.size() %> <%= Lang.t(request, "ASSESSED THIS WEEK", "DINILAI MINGGU INI") %>
                                            </span>
                                        <% } else if (isAdmin) { %>
                                            <span class="sel-badge sel-badge-purple" style="display: inline-block;">
                                                <%= Lang.t(request, "ADMIN ACCESS", "AKSES ADMIN") %> · <%= classOptionsMap.size() %> <%= Lang.t(request, "CLASSES", "KELAS") %>
                                            </span>
                                        <% } %>
                                    </div>
                                </div>
                            </div>
                        <% } else { %>
                            <input type="hidden" name="classId" value="<%= selectedClassId %>">
                        <% } %>

                        <!-- DROPDOWN 2: PILIH NAMA MURID -->
                        <div class="selector-box">
                            <div class="box-icon teal">
                                <%= IconUtil.icon("User", "icon-md") %>
                            </div>
                            <div class="box-content">
                                <label for="studentSelect" class="lbl-teal">
                                    <%= isParent ? Lang.t(request, "CHILD NAME", "NAMA ANAK") : Lang.t(request, "STUDENT NAME", "NAMA MURID") %>
                                </label>

                                <div class="select-wrap">
                                    <select id="studentSelect" name="studentId" class="neo-select" onchange="document.getElementById('selectorForm').submit()">
                                        <% for (Student st : dropdownStudents) { %>
                                            <option value="<%= st.getStudentID() %>" <%= (st.getStudentID() == activeStudent.getStudentID()) ? "selected" : "" %>>
                                                <%= st.getStudentName() %>
                                            </option>
                                        <% } %>
                                    </select>
                                </div>
                                <div style="margin-top: 8px;">
                                    <span class="sel-badge sel-badge-mint" style="display: inline-block;">
                                        <%= dropdownStudents.size() %> <%= isParent ? Lang.t(request, "REGISTERED", "ANAK BERDAFTAR") : Lang.t(request, "IN THIS CLASS", "MURID DALAM KELAS") %>
                                    </span>
                                </div>
                            </div>
                        </div>
                    </form>
                </div>

                <!-- KAD 2: MAKLUMAT MURID AKTIF -->
                <div class="nb-card">
                    <div>
                        <div style="display: flex; align-items: center; gap: 8px; margin-bottom: 6px; flex-wrap: wrap;">
                            <span style="font-size: 0.82rem; font-weight: 700; color: #64748B;">
                                <%= Lang.t(request, "Student ID:", "ID Murid:") %> #<%= activeStudent.getStudentID() %>
                            </span>
                        </div>
                        <h2 style="margin: 0; font-size: 1.8rem; font-weight: 900; letter-spacing: -0.5px;">
                            <%= activeStudent.getStudentName() %>
                        </h2>
                        <p style="margin: 6px 0 0 0; color: #64748B; font-size: 0.88rem; font-weight: 600; max-width: 1080px;">
                            <% if (isParent) { %>
                                <%= Lang.t(request, "Follow your child's early reading, writing and counting progress, along with the teacher's notes.", "Pantau pencapaian perkembangan membaca, menulis, dan mengira awal anak anda serta catatan pemerhatian guru.") %>
                            <% } else if (isAdmin) { %>
                                <%= Lang.t(request, "Review and manage student learning progress records and official assessment reports.", "Semak dan urus log kemajuan pembelajaran murid tadika serta laporan pentaksiran perkembangan rasmi.") %>
                            <% } else { %>
                                <%= Lang.t(request, "Assess early reading, writing and counting. Record your observations and prepare progress reports.", "Nilai pencapaian membaca, menulis, dan mengira awal secara masa nyata. Rekod pemerhatian, selaraskan penanda aras domain, dan jana laporan kemajuan.") %>
                            <% } %>
                        </p>
                    </div>
                </div>

                <!-- KAD 3: JADUAL LAPORAN KEMAJUAN (REKOD TERKINI + REKOD TERDAHULU) -->
                <div class="nb-card">
                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 18px; flex-wrap: wrap; gap: 12px;">
                        <div>
                            <h3 style="margin: 0; font-size: 1.4rem; font-weight: 900;"><%= Lang.t(request, "Progress Reports", "Laporan Kemajuan") %></h3>
                            <p style="margin: 2px 0 0 0; color: #64748B; font-size: 0.82rem; font-weight: 600;">
                                <%= Lang.t(request, "Records shown:", "Memaparkan") %> <%= allDates.size() %> <%= Lang.t(request, "for", "rekod untuk") %> <%= activeStudent.getStudentName() %>
                            </p>
                        </div>
                    </div>

                    <% if (allDates.isEmpty()) { %>
                        <div style="padding: 28px; text-align: center; border: 2px dashed #CBD5E1; border-radius: 18px; color: #64748B; font-weight: 700;">
                            <%= Lang.t(request, "There are no assessment records yet for", "Belum ada rekod penilaian untuk") %> <%= activeStudent.getStudentName() %>.
                        </div>
                    <% } else {
                        String curDateKey = allDates.get(0);
                        LearningProgress curTargetRec = groupedReports.get(curDateKey).get(0);

                        String curDisplayDate = curDateKey;
                        String curMalayDate = curDateKey;
                        for (DateTimeFormatter fmt : supportedParsers) {
                            try {
                                LocalDate pDate = LocalDate.parse(curDateKey.trim(), fmt);
                                curDisplayDate = pDate.format(dmyFormatter);
                                curMalayDate = pDate.getDayOfMonth() + " " + monthNames[pDate.getMonthValue() - 1] + " " + pDate.getYear();
                                break;
                            } catch (Exception ignored) {}
                        }

                        List<String> curTopics = new ArrayList<>();
                        if (curTargetRec.getReadingTopic() != null && !curTargetRec.getReadingTopic().trim().isEmpty()) curTopics.add(curTargetRec.getReadingTopic().trim());
                        if (curTargetRec.getWritingTopic() != null && !curTargetRec.getWritingTopic().trim().isEmpty()) curTopics.add(curTargetRec.getWritingTopic().trim());
                        if (curTargetRec.getCountingTopic() != null && !curTargetRec.getCountingTopic().trim().isEmpty()) curTopics.add(curTargetRec.getCountingTopic().trim());

                        int curTargetPct = (int) Math.round(curTargetRec.getProgressPercentage());
                        String curSummaryText = Lang.t(request, "Record", "Rekod") + " " + curDisplayDate + " • " + Lang.t(request, "Average", "Purata") + " " + curTargetPct + "%";
                    %>
                        <!-- JADUAL 1: REKOD TERKINI -->
                        <div class="nb-table-card">
                            <div class="table-section-banner">
                                <span style="display: inline-flex; align-items: center; gap: 6px;">
                                    <%= IconUtil.icon("Sparkles", "icon-sm") %>
                                    <%= Lang.t(request, "LATEST RECORD", "REKOD TERKINI") %>
                                </span>
                                <span class="nb-badge-mint" style="font-size: 10px;">
                                    <%= Lang.t(request, "Date:", "Tarikh:") %> <%= curDisplayDate %>
                                </span>
                            </div>

                            <table class="nb-table">
                                <thead>
                                    <tr>
                                        <th style="width: 20%;"><%= Lang.t(request, "Date", "Tarikh") %></th>
                                        <th style="width: 62%;"><%= Lang.t(request, "Details", "Kandungan") %></th>
                                        <th style="width: 18%; text-align: center;"><%= Lang.t(request, "Action", "Tindakan") %></th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <tr>
                                        <td style="vertical-align: top; text-align: center; border-bottom: none;">
                                            <div style="font-weight: 900; font-size: 1rem; color: #2D3436;"><%= curDisplayDate %></div>
                                            <div style="font-size: 0.78rem; font-weight: 700; color: #64748B; margin-top: 2px;"><%= curMalayDate %></div>
                                            <div style="margin-top: 8px;">
                                                <span class="nb-badge-mint" style="font-size: 9px; padding: 2px 8px;">
                                                    <%= IconUtil.icon("Star", "icon-xs") %> <%= Lang.t(request, "CURRENT RECORD", "REKOD SEMASA") %>
                                                </span>
                                            </div>
                                        </td>
                                        <td style="vertical-align: top; border-bottom: none;">
                                            <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap; margin-bottom: 8px;">
                                                <span class="domain-pill" style="background: #F3E8FF; color: #7E22CE; border: 1px solid #D8B4FE;">
                                                    <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                                    <%= Lang.t(request, "Reading", "Membaca") %> (<%= skala %> <%= curTargetRec.getReadingRating() %>/5 · <%= curTargetRec.getReadingRating() * 20 %>%)
                                                </span>
                                                <span class="domain-pill" style="background: #FFE4E6; color: #BE185D; border: 1px solid #FDA4AF;">
                                                    <%= IconUtil.icon("PenTool", "icon-xs") %>
                                                    <%= Lang.t(request, "Writing", "Menulis") %> (<%= skala %> <%= curTargetRec.getWritingRating() %>/5 · <%= curTargetRec.getWritingRating() * 20 %>%)
                                                </span>
                                                <span class="domain-pill" style="background: #FEF3C7; color: #92400E; border: 1px solid #FCD34D;">
                                                    <%= IconUtil.icon("BarChart3", "icon-xs") %>
                                                    <%= Lang.t(request, "Counting", "Mengira") %> (<%= skala %> <%= curTargetRec.getCountingRating() %>/5 · <%= curTargetRec.getCountingRating() * 20 %>%)
                                                </span>
                                            </div>
                                            <p style="margin: 6px 0; font-size: 0.83rem; color: #1E293B; font-weight: 700;">
                                                <strong><%= Lang.t(request, "Focus &amp; Topics:", "Fokus &amp; Topik:") %></strong> <%= String.join(" · ", curTopics) %>
                                            </p>
                                        </td>
                                        <td style="vertical-align: top; text-align: center; border-bottom: none;">
                                            <div style="display: flex; flex-direction: column; gap: 8px;">
                                                <a href="<%= request.getContextPath() %>/reportDetail?studentId=<%= activeStudent.getStudentID() %>&reportDate=<%= curDateKey %>"
                                                   class="nb-btn nb-btn-yellow"
                                                   style="width: 100%; font-size: 0.78rem; padding: 6px 12px; text-decoration: none; display: inline-flex; align-items: center; justify-content: center; gap: 6px; box-sizing: border-box;">
                                                    <%= IconUtil.icon("Eye", "icon-xs") %> <%= Lang.t(request, "View", "Lihat") %>
                                                </a>

                                                <% if (isTeacher) { %>
                                                    <a href="<%= request.getContextPath() %>/createProgress.jsp?studentId=<%= activeStudent.getStudentID() %>&reportDate=<%= curDateKey %>"
                                                       class="nb-btn"
                                                       style="width: 100%; font-size: 0.78rem; padding: 6px 12px; text-decoration: none; display: inline-flex; align-items: center; justify-content: center; gap: 6px; box-sizing: border-box;">
                                                        <%= IconUtil.icon("Edit2", "icon-xs") %> <%= Lang.t(request, "Edit", "Sunting") %>
                                                    </a>
                                                <% } %>

                                                <% if (isAdmin) { %>
                                                    <button type="button"
                                                            class="nb-btn nb-btn-danger js-delete-btn"
                                                            style="width: 100%; font-size: 0.78rem; padding: 6px 12px;"
                                                            data-progress-id="<%= curTargetRec.getProgressID() %>"
                                                            data-report-date="<%= curDateKey %>"
                                                            data-student-name="<%= activeStudent.getStudentName().replace("\"", "&quot;") %>"
                                                            data-summary="<%= curSummaryText.replace("\"", "&quot;") %>">
                                                        <%= IconUtil.icon("Trash2", "icon-xs") %> <%= Lang.t(request, "Delete", "Padam") %>
                                                    </button>
                                                <% } %>
                                            </div>
                                        </td>
                                    </tr>
                                </tbody>
                            </table>
                        </div>

                        <!-- JADUAL 2: SEMUA REKOD TERDAHULU BERTINDAN DALAM SATU JADUAL -->
                        <% if (allDates.size() > 1) { %>
                            <div class="nb-table-card" style="margin-bottom: 0;">
                                <div class="table-section-banner table-section-banner-gray">
                                    <span style="display: inline-flex; align-items: center; gap: 6px;">
                                        <%= IconUtil.icon("History", "icon-sm") %>
                                        <%= Lang.t(request, "PREVIOUS RECORDS", "REKOD TERDAHULU") %>
                                    </span>
                                    <span class="nb-badge-gray" style="font-size: 10px;">
                                        <%= allDates.size() - 1 %> <%= Lang.t(request, "Archived", "Rekod Arkib") %>
                                    </span>
                                </div>

                                <table class="nb-table">
                                    <thead>
                                        <tr>
                                            <th style="width: 20%;"><%= Lang.t(request, "Date", "Tarikh") %></th>
                                            <th style="width: 62%;"><%= Lang.t(request, "Details", "Kandungan") %></th>
                                            <th style="width: 18%; text-align: center;"><%= Lang.t(request, "Action", "Tindakan") %></th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <% for (int i = 1; i < allDates.size(); i++) {
                                            String dateKey = allDates.get(i);
                                            LearningProgress rowTargetRec = groupedReports.get(dateKey).get(0);
                                            boolean isLastRow = (i == allDates.size() - 1);

                                            String rowDisplayDate = dateKey;
                                            String malayDate = dateKey;
                                            for (DateTimeFormatter fmt : supportedParsers) {
                                                try {
                                                    LocalDate pDate = LocalDate.parse(dateKey.trim(), fmt);
                                                    rowDisplayDate = pDate.format(dmyFormatter);
                                                    malayDate = pDate.getDayOfMonth() + " " + monthNames[pDate.getMonthValue() - 1] + " " + pDate.getYear();
                                                    break;
                                                } catch (Exception ignored) {}
                                            }

                                            List<String> topicTitles = new ArrayList<>();
                                            if (rowTargetRec.getReadingTopic() != null && !rowTargetRec.getReadingTopic().trim().isEmpty()) topicTitles.add(rowTargetRec.getReadingTopic().trim());
                                            if (rowTargetRec.getWritingTopic() != null && !rowTargetRec.getWritingTopic().trim().isEmpty()) topicTitles.add(rowTargetRec.getWritingTopic().trim());
                                            if (rowTargetRec.getCountingTopic() != null && !rowTargetRec.getCountingTopic().trim().isEmpty()) topicTitles.add(rowTargetRec.getCountingTopic().trim());
                                            String joinedTopics = String.join(" · ", topicTitles);

                                            int rowTargetPct = (int) Math.round(rowTargetRec.getProgressPercentage());
                                            String rowSummaryText = Lang.t(request, "Record", "Rekod") + " " + rowDisplayDate + " • " + Lang.t(request, "Average", "Purata") + " " + rowTargetPct + "%";
                                        %>
                                            <tr>
                                                <td style="vertical-align: top; text-align: center; <%= isLastRow ? "border-bottom: none;" : "" %>">
                                                    <div style="font-weight: 900; font-size: 1rem; color: #2D3436;"><%= rowDisplayDate %></div>
                                                    <div style="font-size: 0.78rem; font-weight: 700; color: #64748B; margin-top: 2px;"><%= malayDate %></div>
                                                    <div style="margin-top: 8px;">
                                                        <span class="nb-badge-gray" style="font-size: 9px; padding: 2px 8px;">
                                                            <%= IconUtil.icon("Clock", "icon-xs") %> <%= Lang.t(request, "ARCHIVED", "ARKIB") %>
                                                        </span>
                                                    </div>
                                                </td>
                                                <td style="vertical-align: top; <%= isLastRow ? "border-bottom: none;" : "" %>">
                                                    <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap; margin-bottom: 8px;">
                                                        <span class="domain-pill" style="background: #F3E8FF; color: #7E22CE; border: 1px solid #D8B4FE;">
                                                            <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                                            <%= Lang.t(request, "Reading", "Membaca") %> (<%= skala %> <%= rowTargetRec.getReadingRating() %>/5 · <%= rowTargetRec.getReadingRating() * 20 %>%)
                                                        </span>
                                                        <span class="domain-pill" style="background: #FFE4E6; color: #BE185D; border: 1px solid #FDA4AF;">
                                                            <%= IconUtil.icon("PenTool", "icon-xs") %>
                                                            <%= Lang.t(request, "Writing", "Menulis") %> (<%= skala %> <%= rowTargetRec.getWritingRating() %>/5 · <%= rowTargetRec.getWritingRating() * 20 %>%)
                                                        </span>
                                                        <span class="domain-pill" style="background: #FEF3C7; color: #92400E; border: 1px solid #FCD34D;">
                                                            <%= IconUtil.icon("BarChart3", "icon-xs") %>
                                                            <%= Lang.t(request, "Counting", "Mengira") %> (<%= skala %> <%= rowTargetRec.getCountingRating() %>/5 · <%= rowTargetRec.getCountingRating() * 20 %>%)
                                                        </span>
                                                    </div>
                                                    <p style="margin: 6px 0; font-size: 0.83rem; color: #1E293B; font-weight: 700;">
                                                        <strong><%= Lang.t(request, "Focus &amp; Topics:", "Fokus &amp; Topik:") %></strong> <%= joinedTopics %>
                                                    </p>
                                                </td>
                                                <td style="vertical-align: top; text-align: center; <%= isLastRow ? "border-bottom: none;" : "" %>">
                                                    <div style="display: flex; flex-direction: column; gap: 8px;">
                                                        <a href="<%= request.getContextPath() %>/reportDetail?studentId=<%= activeStudent.getStudentID() %>&reportDate=<%= dateKey %>"
                                                           class="nb-btn nb-btn-yellow"
                                                           style="width: 100%; font-size: 0.78rem; padding: 6px 12px; text-decoration: none; display: inline-flex; align-items: center; justify-content: center; gap: 6px; box-sizing: border-box;">
                                                            <%= IconUtil.icon("Eye", "icon-xs") %> <%= Lang.t(request, "View", "Lihat") %>
                                                        </a>

                                                        <% if (isTeacher) { %>
                                                            <a href="<%= request.getContextPath() %>/createProgress.jsp?studentId=<%= activeStudent.getStudentID() %>&reportDate=<%= dateKey %>"
                                                               class="nb-btn"
                                                               style="width: 100%; font-size: 0.78rem; padding: 6px 12px; text-decoration: none; display: inline-flex; align-items: center; justify-content: center; gap: 6px; box-sizing: border-box;">
                                                                <%= IconUtil.icon("Edit2", "icon-xs") %> <%= Lang.t(request, "Edit", "Sunting") %>
                                                            </a>
                                                        <% } %>

                                                        <% if (isAdmin) { %>
                                                            <button type="button"
                                                                    class="nb-btn nb-btn-danger js-delete-btn"
                                                                    style="width: 100%; font-size: 0.78rem; padding: 6px 12px;"
                                                                    data-progress-id="<%= rowTargetRec.getProgressID() %>"
                                                                    data-report-date="<%= dateKey %>"
                                                                    data-student-name="<%= activeStudent.getStudentName().replace("\"", "&quot;") %>"
                                                                    data-summary="<%= rowSummaryText.replace("\"", "&quot;") %>">
                                                                <%= IconUtil.icon("Trash2", "icon-xs") %> <%= Lang.t(request, "Delete", "Padam") %>
                                                            </button>
                                                        <% } %>
                                                    </div>
                                                </td>
                                            </tr>
                                        <% } %>
                                    </tbody>
                                </table>
                            </div>
                        <% } %>
                    <% } %>
                </div>

            </div>
        </div>
    </main>
</div>

<!-- MODAL AMARAN HAD PENTAKSIRAN 1 KALI SEMINGGU (GURU) -->
<% if (isTeacher && hasStudentWeeklyRecord) { %>
<div class="wk-modal-overlay" id="weeklyLimitModal">
    <div class="wk-modal-card">
        <div class="wk-modal-top">
            <div class="wk-modal-title-wrap">
                <div class="wk-warn-icon-box">
                    <%= IconUtil.icon("AlertTriangle", "icon-md") %>
                </div>
                <div>
                    <div class="wk-kicker"><%= Lang.t(request, "ASSESSMENT LIMIT: ONCE A WEEK", "HAD PENTAKSIRAN: 1 KALI SEMINGGU") %></div>
                    <h3 class="wk-heading"><%= Lang.t(request, "This Week Already Has a Record", "Rekod Minggu Ini Sudah Wujud") %></h3>
                </div>
            </div>

            <button type="button" class="wk-close-btn" onclick="closeWeeklyLimitModal()" title="<%= Lang.t(request, "Close", "Tutup") %>">
                <%= IconUtil.icon("X", "icon-xs") %>
            </button>
        </div>

        <p class="wk-desc">
            <%= Lang.t(request, "Progress for class", "Pentaksiran kemajuan kelas") %> <strong><%= activeClassName %></strong> <%= Lang.t(request, "has been recorded this week", "sudah direkodkan bagi minggu semasa") %> (<strong><%= classAssessedPupilsCount %>/<%= dropdownStudents.size() %> <%= Lang.t(request, "students", "murid") %></strong>). <%= Lang.t(request, "The selected student,", "Murid aktif") %> <strong><%= activeStudent.getStudentName() %></strong><%= Lang.t(request, ", also has a record for this week.", " juga sudah mempunyai rekod bagi minggu ini.") %>
        </p>

        <div class="wk-info-box">
            <div class="wk-info-row">
                <span class="wk-info-lbl"><%= Lang.t(request, "Existing Record Date", "Tarikh Rekod Sedia Ada") %></span>
                <span class="wk-info-val"><%= weeklyExistingMalay %> (<%= weeklyExistingDay %>)</span>
            </div>
            <div class="wk-info-row">
                <span class="wk-info-lbl"><%= Lang.t(request, "Current Week", "Tempoh Minggu Semasa") %></span>
                <span class="wk-info-val"><%= weekRangeMalay %></span>
            </div>
        </div>

        <p class="wk-sub-note">
            <%= Lang.t(request, "You can view this week's report, update the existing record, or open the class form if some students have not been assessed.", "Anda boleh menyemak laporan minggu ini, mengemaskini rekod sedia ada, atau teruskan ke borang kelas jika terdapat murid yang belum dinilai.") %>
        </p>

        <div class="wk-actions-three">
            <a href="<%= request.getContextPath() %>/reportDetail?studentId=<%= activeStudent.getStudentID() %>&reportDate=<%= weeklyExistingDate %>"
               class="wk-btn-action wk-btn-white">
                <%= IconUtil.icon("Eye", "icon-xs") %>
                <span><%= Lang.t(request, "View Report", "Lihat Laporan") %></span>
            </a>

            <a href="<%= request.getContextPath() %>/createProgress.jsp?studentId=<%= activeStudent.getStudentID() %>&reportDate=<%= weeklyExistingDate %>"
               class="wk-btn-action wk-btn-white">
                <%= IconUtil.icon("Edit2", "icon-xs") %>
                <span><%= Lang.t(request, "Edit Record", "Sunting Rekod") %></span>
            </a>

            <a href="<%= createProgressClassUrl %>"
               class="wk-btn-action wk-btn-yellow">
                <%= IconUtil.icon("Users", "icon-xs") %>
                <span><%= Lang.t(request, "Class Form", "Borang Kelas") %></span>
            </a>
        </div>
    </div>
</div>
<% } %>

<!-- MODAL PENGESAHAN PADAM REKOD (ADMIN SAHAJA) -->
<% if (isAdmin) { %>
<div class="del-modal-overlay" id="deleteConfirmModal">
    <div class="del-modal-box">
        <div class="del-modal-header">
            <div class="del-modal-icon">
                <%= IconUtil.icon("Trash2", "icon-md") %>
            </div>
            <div>
                <h3 style="margin: 0; font-size: 1.2rem; font-weight: 900; color: #1E293B;">
                    <%= Lang.t(request, "Delete Assessment Record?", "Padam Rekod Penilaian?") %>
                </h3>
                <p style="margin: 3px 0 0 0; font-size: 0.78rem; font-weight: 600; color: #64748B;">
                    <%= Lang.t(request, "This will delete the record from the file of", "Tindakan ini akan memadam rekod daripada fail") %> <span id="delModalStudentName"><%= activeStudent.getStudentName() %></span>.
                </p>
            </div>
        </div>

        <form action="<%= request.getContextPath() %>/ProgressServlet" method="POST" style="margin: 0;">
            <input type="hidden" name="action" value="delete">
            <input type="hidden" name="studentID" value="<%= activeStudent.getStudentID() %>">
            <input type="hidden" name="progressID" id="delModalProgressID" value="">
            <input type="hidden" name="reportDate" id="delModalReportDate" value="">

            <div class="del-modal-actions">
                <button type="button" class="btn-modal-cancel" id="btnCancelDelete">
                    <%= Lang.t(request, "Cancel", "Batal") %>
                </button>
                <button type="submit" class="btn-modal-confirm">
                    <%= Lang.t(request, "Confirm Delete", "Sahkan Padam") %>
                </button>
            </div>
        </form>
    </div>
</div>
<% } %>

<script>
    function handleClassChange() {
        const studentSelect = document.getElementById('studentSelect');
        if (studentSelect) {
            studentSelect.disabled = true;
        }
        document.getElementById('selectorForm').submit();
    }

    function openWeeklyLimitModal() {
        const modal = document.getElementById('weeklyLimitModal');
        if (modal) modal.classList.add('show');
    }

    function closeWeeklyLimitModal() {
        const modal = document.getElementById('weeklyLimitModal');
        if (modal) modal.classList.remove('show');
    }

    function closeDeleteModal() {
        const modal = document.getElementById('deleteConfirmModal');
        if (modal) modal.classList.remove('show');
    }

    document.addEventListener('click', function(event) {
        const delBtn = event.target.closest('.js-delete-btn');
        if (delBtn) {
            event.preventDefault();
            const modal = document.getElementById('deleteConfirmModal');
            if (modal) {
                const pidEl = document.getElementById('delModalProgressID');
                const rdateEl = document.getElementById('delModalReportDate');
                const snameEl = document.getElementById('delModalStudentName');

                if (pidEl) pidEl.value = delBtn.getAttribute('data-progress-id') || '';
                if (rdateEl) rdateEl.value = delBtn.getAttribute('data-report-date') || '';
                if (snameEl) snameEl.innerText = delBtn.getAttribute('data-student-name') || '';

                modal.classList.add('show');
            }
            return;
        }

        const wkModalOverlay = document.getElementById('weeklyLimitModal');
        if (event.target === wkModalOverlay) {
            closeWeeklyLimitModal();
            return;
        }

        const modalOverlay = document.getElementById('deleteConfirmModal');
        if (event.target.closest('#btnCancelDelete') || event.target === modalOverlay) {
            closeDeleteModal();
            return;
        }
    });

    document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
            closeDeleteModal();
            closeWeeklyLimitModal();
        }
    });
</script>

<jsp:include page="icons.jsp" />
</body>
</html>