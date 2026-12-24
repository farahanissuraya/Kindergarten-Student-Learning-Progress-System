<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="bean.LearningProgress"%>
<%@ page import="dao.LearningProgressDAO"%>
<%@ page import="util.DatabaseConnection"%>
<%@ page import="util.IconUtil"%>
<%@ page import="java.sql.*"%>
<%@ page import="java.util.*"%>

<%!
    /* ------------------------------------------------------------------
       PENILAIAN MINGGUAN 3M (JADUAL SATU HALAMAN)
       Satu baris = satu murid. Guru pilih skala 1-5 bagi Membaca,
       Menulis dan Mengira, kemudian tekan Simpan.
       ------------------------------------------------------------------ */

    static class PupilRow {
        int id;
        String name;
        int age;
        int classId;
        String className;
        String parentName;
        // 0 = belum dinilai (cikgu pilih sendiri). Dalam mod kemas kini, nilai rekod lama dimuatkan.
        int read = 0, write = 0, count = 0;
        String readComment = "", writeComment = "", countComment = "", homeRec = "";
        int editProgressId = 0;
    }

    static class ClassOpt {
        int id;
        String name;
        int teacherId;
        int pupils;
    }

    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }

    private String escJs(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("'", "\\'")
                .replace("\r", "").replace("\n", "\\n").replace("</", "<\\/");
    }

    /* ------------------------------------------------------------------
       CADANGAN TAJUK IKUT SILIBUS (berasaskan bidang KSPK)
       SILIBUS[umur 4/5/6][0 = Membaca, 1 = Menulis, 2 = Mengira]
       Tambah atau buang tajuk di sini sahaja.
       ------------------------------------------------------------------ */
    private static final String[][][] SILIBUS = {
        { // 4 tahun
            {"Mengenal huruf a hingga z", "Bunyi huruf vokal (a, e, i, o, u)", "Mengecam nama sendiri",
             "Membaca gambar dan bercerita", "Mendengar dan memahami cerita pendek"},
            {"Aktiviti pramenulis (meramas, mengoyak, menggunting)", "Menconteng dan melakar bebas",
             "Menyurih garisan (lurus, condong, lengkung, zig-zag)", "Cara memegang pensel dengan betul",
             "Menyurih bentuk asas"},
            {"Mengisih dan mengelas objek (warna, saiz, bentuk)", "Memadankan objek satu dengan satu",
             "Mengenal nombor 1 hingga 10", "Membilang objek 1 hingga 10",
             "Mengenal bentuk asas (bulatan, segi empat, segi tiga)", "Konsep banyak dan sedikit, besar dan kecil"}
        },
        { // 5 tahun
            {"Bunyi huruf konsonan (fonik)", "Membatang suku kata terbuka (ba, bi, bu)",
             "Membaca perkataan dua suku kata (bola, buku)", "Mengenal huruf besar dan huruf kecil",
             "Membaca perkataan berpandukan gambar", "Membaca frasa mudah"},
            {"Menulis huruf kecil dengan bentuk yang betul", "Menulis huruf besar", "Menulis nama sendiri",
             "Menulis suku kata", "Menyalin perkataan mudah", "Menulis nombor 1 hingga 20"},
            {"Mengenal dan menulis nombor 1 hingga 20", "Membanding nombor (lebih dan kurang)",
             "Menyusun nombor mengikut urutan", "Tambah mudah dalam lingkungan 10 menggunakan objek",
             "Pola dan urutan", "Konsep masa (pagi, petang, malam, hari dalam seminggu)"}
        },
        { // 6 tahun
            {"Suku kata tertutup (-an, -ang, -ing)", "Membaca perkataan seperti makan, rumah",
             "Membaca perkataan yang ada ng, ny, ai, au", "Membaca ayat mudah",
             "Membaca dan memahami petikan pendek", "Membaca dengan sebutan dan intonasi yang betul"},
            {"Menulis perkataan", "Membina dan menulis ayat mudah", "Imlak perkataan mudah",
             "Menggunakan huruf besar dan noktah", "Kekemasan tulisan (saiz dan jarak huruf)"},
            {"Mengenal nombor hingga 100", "Nilai tempat (puluh dan sa)", "Tambah dalam lingkungan 20",
             "Tolak dalam lingkungan 20", "Mengenal wang (syiling dan wang kertas)",
             "Membaca waktu pada jam", "Ukuran (panjang dan pendek, berat dan ringan)"}
        }
    };

    /** Umur kelas: ikut nombor dalam nama kelas (4/5/6), jika tiada guna umur murid. */
    private int topicAge(String className, int pupilAge) {
        if (className != null) {
            for (char ch : className.toCharArray()) {
                if (ch >= '4' && ch <= '6') return ch - '0';
            }
        }
        return (pupilAge >= 4 && pupilAge <= 6) ? pupilAge : 5;
    }

    private String toIsoDate(String d) {
        // dd-MM-yyyy (pautan dari learningProgress.jsp)  ->  yyyy-MM-dd (format input tarikh)
        if (d != null && d.matches("\\d{2}-\\d{2}-\\d{4}")) {
            String[] p = d.split("-");
            return p[2] + "-" + p[1] + "-" + p[0];
        }
        return d;
    }

    private String toOracleDate(String isoDate) {
        // yyyy-MM-dd  ->  dd-MM-yyyy
        if (isoDate != null && isoDate.matches("\\d{4}-\\d{2}-\\d{2}")) {
            String[] p = isoDate.split("-");
            return p[2] + "-" + p[1] + "-" + p[0];
        }
        return isoDate;
    }
%>

<%
    // ===================== 1. BACA PARAMETER =====================
    String paramClassName = request.getParameter("className");
    String paramClassId = request.getParameter("classId");

    int reqStudentId = -1;
    String paramSid = request.getParameter("studentId");
    if (paramSid == null || paramSid.isEmpty()) paramSid = request.getParameter("studentID");
    if (paramSid != null && !paramSid.isEmpty()) {
        try { reqStudentId = Integer.parseInt(paramSid.trim()); } catch (Exception ignored) {}
    }

    String editReportDate = request.getParameter("reportDate");
    boolean isEditMode = editReportDate != null && !editReportDate.trim().isEmpty() && reqStudentId > 0;
    if (isEditMode) editReportDate = toIsoDate(editReportDate.trim());

    // Siapa yang log masuk
    String role = (String) session.getAttribute("role");
    boolean isTeacherRole = "Teacher".equalsIgnoreCase(role);
    int sessionTeacherId = 0;
    Object tidObj = session.getAttribute("teacherID");
    if (tidObj != null) {
        try { sessionTeacherId = Integer.parseInt(tidObj.toString()); } catch (Exception ignored) {}
    }
    String assessorName = session.getAttribute("teacherName") != null
            ? session.getAttribute("teacherName").toString()
            : (session.getAttribute("userName") != null ? session.getAttribute("userName").toString() : "-");

    // ===================== 2. AMBIL DATA DARI DATABASE =====================
    List<ClassOpt> allClasses = new ArrayList<>();
    List<PupilRow> allPupils = new ArrayList<>();
    Map<Integer, List<String>> existingDates = new HashMap<>();   // studentID -> [yyyy-MM-dd, ...]
    String loadError = null;

    try (Connection conn = DatabaseConnection.getConnection()) {
        String sqlClass = "SELECT c.classID, c.className, c.teacherID, " +
                          "(SELECT COUNT(*) FROM STUDENT s WHERE s.classID = c.classID) AS pupils " +
                          "FROM CLASS c ORDER BY c.className ASC";
        try (PreparedStatement ps = conn.prepareStatement(sqlClass); ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                ClassOpt c = new ClassOpt();
                c.id = rs.getInt("classID");
                c.name = rs.getString("className") != null ? rs.getString("className").trim() : (Lang.t(request, "Class ", "Kelas ") + c.id);
                c.teacherId = rs.getInt("teacherID");
                c.pupils = rs.getInt("pupils");
                allClasses.add(c);
            }
        }

        String sqlPupil = "SELECT s.studentID, s.studentName, s.studentAge, s.classID, c.className, p.parentName " +
                          "FROM STUDENT s " +
                          "LEFT JOIN CLASS c ON s.classID = c.classID " +
                          "LEFT JOIN PARENT p ON s.parentID = p.parentID " +
                          "ORDER BY s.studentName ASC";
        try (PreparedStatement ps = conn.prepareStatement(sqlPupil); ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                PupilRow r = new PupilRow();
                r.id = rs.getInt("studentID");
                r.name = rs.getString("studentName");
                r.age = rs.getInt("studentAge");
                r.classId = rs.getInt("classID");
                r.className = rs.getString("className") != null ? rs.getString("className").trim() : Lang.t(request, "No Class", "Tiada Kelas");
                r.parentName = rs.getString("parentName") != null ? rs.getString("parentName").trim() : "-";
                allPupils.add(r);
            }
        }

        String sqlDates = "SELECT DISTINCT studentID, TO_CHAR(progressDate, 'YYYY-MM-DD') AS pDate " +
                          "FROM LEARNINGPROGRESS WHERE progressDate IS NOT NULL";
        try (PreparedStatement ps = conn.prepareStatement(sqlDates); ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                existingDates.computeIfAbsent(rs.getInt("studentID"), k -> new ArrayList<>()).add(rs.getString("pDate"));
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
        loadError = Lang.t(request, "Could not read data from the database: ", "Tidak dapat membaca data dari pangkalan data: ") + e.getMessage();
    }

    // Guru hanya nampak kelas sendiri (jika admin sudah tetapkan). Jika belum, papar semua kelas.
    List<ClassOpt> classOptions = new ArrayList<>();
    if (isTeacherRole && sessionTeacherId > 0) {
        for (ClassOpt c : allClasses) if (c.teacherId == sessionTeacherId) classOptions.add(c);
    }
    if (classOptions.isEmpty()) classOptions = allClasses;

    // ===================== 3. TENTUKAN MURID YANG DIPAPAR =====================
    List<PupilRow> rows = new ArrayList<>();
    ClassOpt selectedClass = null;
    String readTopic = "", writeTopic = "", countTopic = "";
    // Tadika cuti Sabtu dan Ahad: pada hujung minggu, tarikh asal borang ialah Jumaat yang lepas
    java.time.LocalDate schoolDay = java.time.LocalDate.now();
    while (schoolDay.getDayOfWeek().getValue() > 5) schoolDay = schoolDay.minusDays(1);
    String formDate = schoolDay.toString();

    if (isEditMode) {
        // ---- MOD KEMAS KINI: satu murid, satu rekod lama ----
        for (PupilRow r : allPupils) {
            if (r.id == reqStudentId) { rows.add(r); break; }
        }
        if (!rows.isEmpty()) {
            PupilRow r = rows.get(0);
            for (ClassOpt c : allClasses) if (c.id == r.classId) selectedClass = c;
            formDate = editReportDate.matches("\\d{4}-\\d{2}-\\d{2}") ? editReportDate : formDate;

            List<LearningProgress> old = new LearningProgressDAO().getRecordsByStudentAndDate(r.id, toOracleDate(editReportDate));
            if (!old.isEmpty()) {
                LearningProgress lp = old.get(0);
                r.editProgressId = lp.getProgressID();
                r.read = lp.getReadingRating() > 0 ? lp.getReadingRating() : 4;
                r.write = lp.getWritingRating() > 0 ? lp.getWritingRating() : 4;
                r.count = lp.getCountingRating() > 0 ? lp.getCountingRating() : 4;
                r.readComment = lp.getReadingComment() != null ? lp.getReadingComment() : "";
                r.writeComment = lp.getWritingComment() != null ? lp.getWritingComment() : "";
                r.countComment = lp.getCountingComment() != null ? lp.getCountingComment() : "";
                r.homeRec = lp.getHomeRecommendation() != null ? lp.getHomeRecommendation() : "";
                readTopic = lp.getReadingTopic() != null ? lp.getReadingTopic() : "";
                writeTopic = lp.getWritingTopic() != null ? lp.getWritingTopic() : "";
                countTopic = lp.getCountingTopic() != null ? lp.getCountingTopic() : "";
            } else {
                isEditMode = false; // rekod tidak dijumpai: jadikan rekod baharu
            }
        }
    } else {
        // ---- MOD BIASA: seluruh kelas ----
        if (paramClassId != null) {
            for (ClassOpt c : classOptions) if (String.valueOf(c.id).equals(paramClassId.trim())) selectedClass = c;
        }
        if (selectedClass == null && paramClassName != null) {
            for (ClassOpt c : classOptions) if (c.name.equalsIgnoreCase(paramClassName.trim())) selectedClass = c;
        }
        if (selectedClass == null && reqStudentId > 0) {
            for (PupilRow r : allPupils) if (r.id == reqStudentId)
                for (ClassOpt c : classOptions) if (c.id == r.classId) selectedClass = c;
        }
        if (selectedClass == null && !classOptions.isEmpty()) selectedClass = classOptions.get(0);

        if (selectedClass != null) {
            for (PupilRow r : allPupils) if (r.classId == selectedClass.id) rows.add(r);
        }
    }

    int classAge = rows.isEmpty() ? 5 : rows.get(0).age;
    int ageForTopics = topicAge(selectedClass != null ? selectedClass.name : null, classAge);
    String[][] topicList = SILIBUS[ageForTopics - 4];
    String[][] topicFields = {   // {id input, label, warna badge, nilai sedia ada}
        {"readingTopic",  Lang.t(request, "Reading", "Membaca"), "badge-yellow", readTopic},
        {"writingTopic",  Lang.t(request, "Writing", "Menulis"), "badge-coral",  writeTopic},
        {"countingTopic", Lang.t(request, "Counting", "Mengira"), "badge-mint",   countTopic}
    };

    // Tajuk yang pernah ditaip sendiri oleh cikgu untuk kelas ini (selain silibus), paling baharu dahulu
    List<List<String>> ownTopics = new ArrayList<>();
    for (int i = 0; i < topicFields.length; i++) ownTopics.add(new ArrayList<String>());
    if (selectedClass != null) {
        try (Connection conn = DatabaseConnection.getConnection()) {
            for (int i = 0; i < topicFields.length; i++) {
                String col = topicFields[i][0];   // nama kolum tetap: readingTopic, writingTopic, countingTopic
                String sqlOwn = "SELECT lp." + col + " AS topic FROM LEARNINGPROGRESS lp " +
                                "JOIN STUDENT s ON lp.studentID = s.studentID " +
                                "WHERE s.classID = ? AND lp." + col + " IS NOT NULL " +
                                "GROUP BY lp." + col + " ORDER BY MAX(lp.progressDate) DESC";
                try (PreparedStatement ps = conn.prepareStatement(sqlOwn)) {
                    ps.setInt(1, selectedClass.id);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next() && ownTopics.get(i).size() < 10) {
                            String t = rs.getString("topic");
                            if (t == null || t.trim().isEmpty()) continue;
                            t = t.trim();
                            boolean known = false;
                            for (String opt : topicList[i]) if (opt.equalsIgnoreCase(t)) known = true;
                            for (String opt : ownTopics.get(i)) if (opt.equalsIgnoreCase(t)) known = true;
                            if (!known) ownTopics.get(i).add(t);
                        }
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();   // senarai silibus masih boleh digunakan
        }
    }
    String errorMessage = (String) request.getAttribute("errorMessage");
    String backUrl = request.getContextPath() + "/ProgressServlet" + (reqStudentId > 0 ? "?studentId=" + reqStudentId : "");
    String[] scaleNames = {"", Lang.status(request, "Not Started"), Lang.status(request, "Emerging"),
                           Lang.status(request, "Developing"), Lang.status(request, "Proficient"), Lang.status(request, "Mastered")};
    String[][] domains = {
        {"read",  Lang.t(request, "Reading", "Membaca"), "badge-yellow"},
        {"write", Lang.t(request, "Writing", "Menulis"), "badge-coral"},
        {"count", Lang.t(request, "Counting", "Mengira"), "badge-mint"}
    };
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= isEditMode ? Lang.t(request, "Update Assessment", "Kemas Kini Penilaian") : Lang.t(request, "Weekly 3M Assessment", "Penilaian Mingguan 3M") %> - Keedflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/createProgress.css?v=30">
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
            <div class="nb-wrapper">

                <!-- ================= TAJUK HALAMAN ================= -->
                <div class="cp-header nb-card">
                    <a href="<%= backUrl %>" class="nb-btn cp-back">
                        <%= IconUtil.icon("ArrowLeft", "icon-xs") %><span><%= Lang.t(request, "Back", "Kembali") %></span>
                    </a>
                    <div class="cp-header-text">
                        <span class="nb-badge badge-purple"><%= isEditMode ? Lang.t(request, "Update record", "Kemas kini rekod") : Lang.t(request, "Weekly 3M assessment", "Penilaian mingguan 3M") %></span>
                        <h1><%= isEditMode ? Lang.t(request, "Edit student assessment", "Ubah penilaian murid") : Lang.t(request, "Assess students this week", "Nilai murid minggu ini") %></h1>
                        <p>
                            <% if (isEditMode) { %>
                                <%= Lang.t(request, "Change what you need, review, then save.", "Ubah apa yang perlu, semak, kemudian simpan.") %>
                            <% } else { %>
                                <%= Lang.t(request, "Follow 3 steps: choose topics, assess students, then review and save.", "Ikut 3 langkah: pilih tajuk, nilai murid, kemudian semak dan simpan.") %>
                            <% } %>
                        </p>
                    </div>
                    <div class="cp-assessor"><%= Lang.t(request, "Assessor", "Penilai") %><br><strong><%= esc(assessorName) %></strong></div>
                </div>

                <% if (loadError != null) { %>
                    <div class="cp-alert cp-alert-error"><%= esc(loadError) %></div>
                <% } %>
                <% if (errorMessage != null) { %>
                    <div class="cp-alert cp-alert-error"><%= esc(errorMessage) %></div>
                <% } %>

                <form action="${pageContext.request.contextPath}/createProgress" method="POST" id="cpForm" novalidate onsubmit="return beforeSubmit()">
                    <input type="hidden" name="submissionMode" value="table">
                    <input type="hidden" name="studentIDs" id="studentIDsInput" value="">

                    <!-- ================= PENUNJUK LANGKAH ================= -->
                    <nav class="cp-steps" aria-label="<%= Lang.t(request, "Assessment steps", "Langkah penilaian") %>">
                        <button type="button" class="cp-step" id="stepBtn1" onclick="goStep(1)">
                            <span class="cp-step-dot">1</span>
                            <span class="cp-step-text"><strong><%= Lang.t(request, "Choose topics", "Pilih tajuk") %></strong><small id="stepInfo1"><%= Lang.t(request, "Class, date and topics", "Kelas, tarikh dan tajuk") %></small></span>
                        </button>
                        <button type="button" class="cp-step" id="stepBtn2" onclick="goStep(2)">
                            <span class="cp-step-dot">2</span>
                            <span class="cp-step-text"><strong><%= Lang.t(request, "Assess students", "Nilai murid") %></strong><small id="stepInfo2"><%= Lang.t(request, "Scale 1 to 5", "Skala 1 hingga 5") %></small></span>
                        </button>
                        <button type="button" class="cp-step" id="stepBtn3" onclick="goStep(3)">
                            <span class="cp-step-dot">3</span>
                            <span class="cp-step-text"><strong><%= Lang.t(request, "Review and save", "Semak dan simpan") %></strong><small><%= Lang.t(request, "Make sure all is correct", "Pastikan semua betul") %></small></span>
                        </button>
                    </nav>

                    <!-- ================= LANGKAH 1: KELAS, TARIKH, TAJUK ================= -->
                    <div class="nb-card cp-panel" id="panel1">
                        <div class="cp-section-title">
                            <span class="cp-step-num">1</span>
                            <div>
                                <h2><%= Lang.t(request, "Class, date and topics", "Kelas, tarikh dan tajuk") %></h2>
                                <p><%= Lang.t(request, "These topics are shared by all students in the class.", "Tajuk ini dikongsi untuk semua murid dalam kelas.") %></p>
                            </div>
                        </div>

                        <div class="cp-grid-2">
                            <div>
                                <label class="cp-label" for="classSelect"><%= Lang.t(request, "Class", "Kelas") %></label>
                                <% if (isEditMode) { %>
                                    <div class="cp-static-field"><%= esc(rows.isEmpty() ? "-" : rows.get(0).className) %></div>
                                <% } else { %>
                                    <select id="classSelect" class="nb-select" onchange="changeClass(this.value)"
                                            data-current="<%= selectedClass != null ? selectedClass.id : "" %>">
                                        <% for (ClassOpt c : classOptions) { %>
                                            <option value="<%= c.id %>" <%= (selectedClass != null && selectedClass.id == c.id) ? "selected" : "" %>>
                                                <%= esc(c.name) %> (<%= c.pupils %> <%= c.pupils == 1 ? Lang.t(request, "student", "murid") : Lang.t(request, "students", "murid") %>)
                                            </option>
                                        <% } %>
                                    </select>
                                <% } %>
                            </div>
                            <div>
                                <label class="cp-label" for="progressDate"><%= Lang.t(request, "Assessment date", "Tarikh penilaian") %></label>
                                <input type="date" class="nb-input" id="progressDate" name="progressDate"
                                       value="<%= formDate %>" required aria-describedby="dateHint"
                                       onchange="checkSchoolDay(); refreshWeekChecks()">
                                <input type="hidden" name="oldProgressDate" value="<%= isEditMode ? esc(editReportDate) : "" %>">
                                <p class="cp-date-hint" id="dateHint"><%= Lang.t(request, "Monday to Friday only", "Isnin hingga Jumaat sahaja") %></p>
                            </div>
                        </div>

                        <div class="cp-topics">
                            <p class="cp-topic-hint">
                                <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                <span><%= Lang.t(request, "Click a box to see the syllabus topics for", "Klik kotak untuk lihat tajuk silibus") %> <strong><%= Lang.t(request, "age ", "") %><%= ageForTopics %><%= Lang.t(request, "", " tahun") %></strong><%= Lang.t(request, ", or type to search.", ", atau taip untuk cari.") %>
                                <%= Lang.t(request, "If your topic is not listed, type it and press", "Jika tajuk anda tiada, taip dan tekan") %> <strong><%= Lang.t(request, "Add", "Tambah") %></strong>.</span>
                            </p>
                            <div class="cp-grid-3">
                            <% for (int ti = 0; ti < topicFields.length; ti++) {
                                   String fid = topicFields[ti][0];
                                   String current = topicFields[ti][3];
                                   int optNo = 0; %>
                                <div class="cp-combo" data-fid="<%= fid %>">
                                    <label class="cp-label" for="<%= fid %>Box"><span class="nb-badge <%= topicFields[ti][2] %>"><%= topicFields[ti][1] %></span> <%= Lang.t(request, "Topic", "Tajuk") %> <span class="req">*</span></label>
                                    <%-- Nilai sebenar yang dihantar ke servlet --%>
                                    <input type="hidden" id="<%= fid %>" name="<%= fid %>" value="<%= esc(current) %>">
                                    <div class="cp-combo-field">
                                        <input type="text" class="nb-input cp-combo-box" id="<%= fid %>Box" value="<%= esc(current) %>"
                                               maxlength="200" autocomplete="off" placeholder="<%= Lang.t(request, "Search or type a topic", "Cari atau taip tajuk") %>"
                                               role="combobox" aria-expanded="false" aria-autocomplete="list" aria-controls="<%= fid %>List">
                                        <button type="button" class="cp-combo-arrow" tabindex="-1" aria-label="<%= Lang.t(request, "Open topic list", "Buka senarai tajuk") %>"></button>
                                        <ul class="cp-combo-list" id="<%= fid %>List" role="listbox" hidden>
                                            <% if (!ownTopics.get(ti).isEmpty()) { %>
                                                <li class="cp-combo-group" role="presentation"><%= Lang.t(request, "Used before", "Pernah anda guna") %></li>
                                                <% for (String opt : ownTopics.get(ti)) { %>
                                                    <li class="cp-combo-opt" role="option" id="<%= fid %>Opt<%= optNo++ %>" data-value="<%= esc(opt) %>"><%= esc(opt) %></li>
                                                <% } %>
                                            <% } %>
                                            <li class="cp-combo-group" role="presentation"><%= Lang.t(request, "Syllabus: age ", "Silibus ") %><%= ageForTopics %><%= Lang.t(request, "", " tahun") %></li>
                                            <% for (String opt : topicList[ti]) { %>
                                                <li class="cp-combo-opt" role="option" id="<%= fid %>Opt<%= optNo++ %>" data-value="<%= esc(opt) %>"><%= esc(opt) %></li>
                                            <% } %>
                                            <li class="cp-combo-opt cp-combo-add" role="option" id="<%= fid %>Add" hidden></li>
                                        </ul>
                                    </div>
                                    <p class="cp-combo-msg" id="<%= fid %>Msg" role="status"></p>
                                </div>
                            <% } %>
                            </div>
                        </div>

                        <% if (rows.isEmpty()) { %>
                            <div class="cp-empty cp-empty-top">
                                <% if (classOptions.isEmpty()) { %>
                                    <%= Lang.t(request, "No classes yet. Ask the admin to add a class in the", "Belum ada kelas. Minta admin tambah kelas di menu") %> <strong><%= Lang.t(request, "Class", "Kelas") %></strong><%= Lang.t(request, " menu.", ".") %>
                                <% } else { %>
                                    <%= Lang.t(request, "No students in this class yet. Choose another class.", "Tiada murid dalam kelas ini lagi. Pilih kelas lain.") %>
                                <% } %>
                            </div>
                        <% } %>
                    </div>

                    <!-- ================= LANGKAH 2: NILAI MURID ================= -->
                    <div class="nb-card cp-panel" id="panel2" hidden>
                        <div class="cp-section-title cp-section-title-row">
                            <div class="cp-section-title">
                                <span class="cp-step-num">2</span>
                                <div>
                                    <h2><%= Lang.t(request, "Assess each student", "Nilai setiap murid") %></h2>
                                    <p><%= Lang.t(request, "Click one number for each student. Numbers in", "Klik satu nombor bagi setiap murid. Nombor") %> <span class="cp-low-text"><%= Lang.t(request, "red", "merah") %></span> <%= Lang.t(request, "are below the target (Scale 4) and parents will be notified.", "bermaksud di bawah sasaran (Skala 4) dan ibu bapa akan dimaklumkan.") %>
                                       <% if (!isEditMode) { %><%= Lang.t(request, "Untick", "Buang tanda") %> <strong><%= Lang.t(request, "Present", "Hadir") %></strong> <%= Lang.t(request, "if the student is absent.", "jika murid tidak hadir.") %><% } %></p>
                                </div>
                            </div>
                        </div>

                        <div class="cp-guide">
                            <p><%= Lang.t(request, "Choose a number based on what the student", "Pilih nombor ikut apa yang murid") %> <strong><%= Lang.t(request, "can do", "boleh buat") %></strong> <%= Lang.t(request, "this week:", "minggu ini:") %></p>
                            <ol>
                                <li><b>1</b> <%= Lang.t(request, "Cannot do it yet, even with help", "Belum boleh, walaupun dibantu") %></li>
                                <li><b>2</b> <%= Lang.t(request, "Can do it with a lot of help", "Boleh, tetapi perlu banyak bantuan") %></li>
                                <li><b>3</b> <%= Lang.t(request, "Can do it with a little help", "Boleh, dengan sedikit bantuan") %></li>
                                <li><b>4</b> <%= Lang.t(request, "Can do it alone", "Boleh buat sendiri") %> <em>(<%= Lang.t(request, "target", "sasaran") %>)</em></li>
                                <li><b>5</b> <%= Lang.t(request, "Excellent, can help friends", "Sangat baik, boleh tunjuk ajar rakan") %></li>
                            </ol>
                        </div>

                        <% if (!rows.isEmpty()) { %>
                        <div class="cp-table-wrap">
                            <table class="cp-table">
                                <thead>
                                    <tr>
                                        <% if (!isEditMode) { %><th class="col-present"><%= Lang.t(request, "Present", "Hadir") %></th><% } %>
                                        <th class="col-name"><%= Lang.t(request, "Student", "Murid") %></th>
                                        <% for (String[] d : domains) { %>
                                            <th class="col-scale">
                                                <span class="nb-badge <%= d[2] %>"><%= d[1] %></span>
                                            </th>
                                        <% } %>
                                        <th class="col-note"><%= Lang.t(request, "Comment", "Komen") %></th>
                                    </tr>
                                </thead>
                                <tbody>
                                <% for (PupilRow r : rows) {
                                       int[] vals = {r.read, r.write, r.count}; %>
                                    <tr class="cp-row" id="row_<%= r.id %>" data-sid="<%= r.id %>" data-name="<%= esc(r.name) %>">
                                        <% if (!isEditMode) { %>
                                        <td class="col-present">
                                            <label class="cp-check">
                                                <input type="checkbox" class="present-box" id="present_<%= r.id %>" checked onchange="onPresentChange(<%= r.id %>)">
                                                <span></span>
                                            </label>
                                        </td>
                                        <% } %>
                                        <td class="col-name">
                                            <div class="cp-pupil">
                                                <div>
                                                    <div class="cp-pupil-name"><%= esc(r.name) %></div>
                                                    <div class="cp-week-warn" id="weekWarn_<%= r.id %>"></div>
                                                    <div class="cp-low-tag"><%= Lang.t(request, "Needs attention", "Perlu dipantau") %></div>
                                                    <div class="cp-absent-tag"><%= Lang.t(request, "Absent, not saved", "Tidak hadir, tidak disimpan") %></div>
                                                </div>
                                            </div>
                                            <% if (r.editProgressId > 0) { %>
                                                <input type="hidden" name="editProgressID_<%= r.id %>" value="<%= r.editProgressId %>">
                                            <% } %>
                                        </td>
                                        <% for (int di = 0; di < domains.length; di++) {
                                               String dk = domains[di][0]; %>
                                            <td class="col-scale">
                                                <div class="cp-scale cp-scale-<%= dk %>" role="radiogroup" aria-label="<%= domains[di][1] %> <%= Lang.t(request, "for", "untuk") %> <%= esc(r.name) %>">
                                                    <% for (int s = 1; s <= 5; s++) { %>
                                                        <label class="cp-scale-opt <%= s < 4 ? "low" : "" %>" title="<%= s %> - <%= scaleNames[s] %>">
                                                            <input type="radio" name="<%= dk %>_<%= r.id %>" value="<%= s %>" <%= vals[di] == s ? "checked" : "" %> onchange="updateSummary()">
                                                            <span><%= s %></span>
                                                        </label>
                                                    <% } %>
                                                </div>
                                            </td>
                                        <% } %>
                                        <td class="col-note">
                                            <button type="button" class="nb-btn cp-note-btn" id="noteBtn_<%= r.id %>" onclick="toggleNotes(<%= r.id %>)">
                                                <%= IconUtil.icon("MessageSquare", "icon-xs") %><span><%= Lang.t(request, "Add", "Tambah") %></span>
                                            </button>
                                        </td>
                                    </tr>
                                    <tr class="cp-note-row" id="notes_<%= r.id %>" <%= isEditMode ? "" : "hidden" %>>
                                        <td colspan="<%= isEditMode ? 5 : 6 %>">
                                            <div class="cp-note-grid">
                                                <div>
                                                    <label class="cp-label" for="readC_<%= r.id %>"><%= Lang.t(request, "Reading Comment", "Komen Membaca") %></label>
                                                    <textarea class="nb-textarea" rows="2" id="readC_<%= r.id %>" name="readComment_<%= r.id %>" oninput="markNote(<%= r.id %>)"><%= esc(r.readComment) %></textarea>
                                                </div>
                                                <div>
                                                    <label class="cp-label" for="writeC_<%= r.id %>"><%= Lang.t(request, "Writing Comment", "Komen Menulis") %></label>
                                                    <textarea class="nb-textarea" rows="2" id="writeC_<%= r.id %>" name="writeComment_<%= r.id %>" oninput="markNote(<%= r.id %>)"><%= esc(r.writeComment) %></textarea>
                                                </div>
                                                <div>
                                                    <label class="cp-label" for="countC_<%= r.id %>"><%= Lang.t(request, "Counting Comment", "Komen Mengira") %></label>
                                                    <textarea class="nb-textarea" rows="2" id="countC_<%= r.id %>" name="countComment_<%= r.id %>" oninput="markNote(<%= r.id %>)"><%= esc(r.countComment) %></textarea>
                                                </div>
                                                <div>
                                                    <label class="cp-label" for="home_<%= r.id %>"><%= Lang.t(request, "Home activity (for this student only)", "Aktiviti di rumah (khas untuk murid ini)") %></label>
                                                    <textarea class="nb-textarea" rows="2" id="home_<%= r.id %>" name="home_<%= r.id %>" oninput="markNote(<%= r.id %>)"
                                                              placeholder="<%= isEditMode ? Lang.t(request, "Suggestion for parents", "Cadangan untuk ibu bapa") : Lang.t(request, "Leave empty to use the class suggestion in Step 3", "Kosongkan untuk guna cadangan kelas di Langkah 3") %>"><%= esc(r.homeRec) %></textarea>
                                                </div>
                                            </div>
                                        </td>
                                    </tr>
                                <% } %>
                                </tbody>
                            </table>
                        </div>
                        <% } %>
                    </div>

                    <!-- ================= LANGKAH 3: SEMAK DAN SIMPAN ================= -->
                    <div class="nb-card cp-panel" id="panel3" hidden>
                        <div class="cp-section-title">
                            <span class="cp-step-num">3</span>
                            <div>
                                <h2><%= Lang.t(request, "Review before saving", "Semak sebelum simpan") %></h2>
                                <p><%= Lang.t(request, "If something is wrong, press", "Jika ada yang salah, tekan") %> <strong><%= Lang.t(request, "Edit", "Ubah") %></strong>. <%= Lang.t(request, "The assessment is not saved until you press Save.", "Penilaian belum disimpan sehingga anda tekan Simpan.") %></p>
                            </div>
                        </div>

                        <div class="cp-review-box">
                            <div class="cp-review-head">
                                <h3><%= Lang.t(request, "Topics this week", "Tajuk minggu ini") %></h3>
                                <button type="button" class="nb-btn" onclick="goStep(1)"><%= Lang.t(request, "Edit topics", "Ubah tajuk") %></button>
                            </div>
                            <dl class="cp-review-info">
                                <div><dt><%= Lang.t(request, "Class", "Kelas") %></dt><dd><%= esc(selectedClass != null ? selectedClass.name : "-") %></dd></div>
                                <div><dt><%= Lang.t(request, "Date", "Tarikh") %></dt><dd id="rvDate"></dd></div>
                                <div><dt><%= Lang.t(request, "Reading", "Membaca") %></dt><dd id="rvReading"></dd></div>
                                <div><dt><%= Lang.t(request, "Writing", "Menulis") %></dt><dd id="rvWriting"></dd></div>
                                <div><dt><%= Lang.t(request, "Counting", "Mengira") %></dt><dd id="rvCounting"></dd></div>
                            </dl>
                        </div>

                        <div class="cp-review-head">
                            <h3><%= Lang.t(request, "Student assessment", "Penilaian murid") %></h3>
                            <button type="button" class="nb-btn" onclick="goStep(2)"><%= Lang.t(request, "Edit assessment", "Ubah penilaian") %></button>
                        </div>
                        <div class="cp-table-wrap">
                            <table class="cp-table cp-review-table">
                                <thead>
                                    <tr><th><%= Lang.t(request, "Student", "Murid") %></th><th><%= Lang.t(request, "Reading", "Membaca") %></th><th><%= Lang.t(request, "Writing", "Menulis") %></th><th><%= Lang.t(request, "Counting", "Mengira") %></th><th><%= Lang.t(request, "Comment", "Komen") %></th></tr>
                                </thead>
                                <tbody id="rvRows"></tbody>
                            </table>
                        </div>

                        <% if (!isEditMode) { %>
                        <div class="cp-home">
                            <label class="cp-label" for="defaultHome"><%= Lang.t(request, "Home activity for parents", "Aktiviti di rumah untuk ibu bapa") %> <span class="cp-optional">(<%= Lang.t(request, "optional", "pilihan") %>)</span></label>
                            <textarea class="nb-textarea" rows="2" id="defaultHome" name="defaultHome"
                                      placeholder="<%= Lang.t(request, "Example: Spend 10 minutes reading a picture book with your child every day.", "Contoh: Luangkan 10 minit membaca buku bergambar bersama anak setiap hari.") %>"></textarea>
                            <p class="cp-home-note"><%= Lang.t(request, "Sent to all parents in the class, except for students you gave their own suggestion.", "Dihantar kepada semua ibu bapa dalam kelas, kecuali murid yang anda beri cadangan khas.") %></p>
                        </div>
                        <% } %>
                    </div>

                    <!-- ================= BAR BAWAH (SENTIASA NAMPAK) ================= -->
                    <% if (!rows.isEmpty()) { %>
                    <div class="cp-savebar">
                        <div class="cp-summary" id="summaryText">-</div>
                        <div class="cp-savebar-actions">
                            <a href="<%= backUrl %>" class="nb-btn" id="cancelBtn"><%= Lang.t(request, "Cancel", "Batal") %></a>
                            <button type="button" class="nb-btn" id="prevBtn" onclick="goStep(step - 1)" hidden><%= Lang.t(request, "Previous", "Sebelumnya") %></button>
                            <button type="button" class="nb-btn nb-btn-yellow" id="nextBtn" onclick="goStep(step + 1)"><%= Lang.t(request, "Next", "Seterusnya") %></button>
                            <button type="submit" class="nb-btn nb-btn-yellow" id="saveBtn" hidden>
                                <%= IconUtil.icon("Save", "icon-xs") %><span id="saveBtnLabel"><%= Lang.t(request, "Save", "Simpan") %></span>
                            </button>
                        </div>
                    </div>
                    <% } %>
                </form>

            </div>
        </div>
    </main>
</div>

<script>
    var IS_EDIT = <%= isEditMode %>;
    var EDIT_DATE = "<%= isEditMode ? escJs(editReportDate) : "" %>";
    var CTX = "<%= escJs(request.getContextPath()) %>";
    var formDirty = false;

    // Bilangan ikut bahasa: "1 student", "2 students" / "2 murid"
    function countPupils(n) { return n + (n === 1 ? "<%= Lang.t(request, " student", " murid") %>" : "<%= Lang.t(request, " students", " murid") %>"); }
    function countRecords(n) { return n + (n === 1 ? "<%= Lang.t(request, " record", " rekod") %>" : "<%= Lang.t(request, " records", " rekod") %>"); }

    // Tarikh rekod sedia ada bagi setiap murid (untuk amaran "sudah dinilai minggu ini")
    var existingDates = {
    <% boolean firstEntry = true;
       for (PupilRow r : rows) {
           List<String> ds = existingDates.get(r.id);
           if (ds == null || ds.isEmpty()) continue; %>
        <%= firstEntry ? "" : "," %>"<%= r.id %>": [<% for (int i = 0; i < ds.size(); i++) { %><%= i > 0 ? "," : "" %>"<%= escJs(ds.get(i)) %>"<% } %>]
    <%     firstEntry = false;
       } %>
    };

    function allRows() {
        return Array.prototype.slice.call(document.querySelectorAll("tr.cp-row"));
    }

    function isPresent(sid) {
        var box = document.getElementById("present_" + sid);
        return box ? box.checked : true;
    }

    function getScale(dk, sid) {
        var el = document.querySelector('input[name="' + dk + '_' + sid + '"]:checked');
        return el ? parseInt(el.value, 10) : 0;
    }

    // Sudah dipilih skala bagi ketiga-tiga bidang?
    function isRated(sid) {
        return getScale("read", sid) > 0 && getScale("write", sid) > 0 && getScale("count", sid) > 0;
    }

    // ---------- Tukar kelas: muat semula halaman ----------
    function changeClass(classId) {
        var sel = document.getElementById("classSelect");
        if (formDirty && !confirm("<%= Lang.t(request, "Your changes are not saved yet. Change class anyway?", "Perubahan dalam jadual belum disimpan. Tukar kelas juga?") %>")) {
            sel.value = sel.getAttribute("data-current");
            return;
        }
        formDirty = false;
        window.location.href = CTX + "/createProgress.jsp?classId=" + encodeURIComponent(classId);
    }

    // ---------- Tajuk: cari dalam senarai, atau tambah tajuk baharu ----------
    function setupCombo(root) {
        var fid = root.dataset.fid;
        var hidden = document.getElementById(fid);          // nilai yang disimpan
        var box = document.getElementById(fid + "Box");     // kotak carian
        var list = document.getElementById(fid + "List");
        var addOpt = document.getElementById(fid + "Add");
        var msg = document.getElementById(fid + "Msg");
        var active = null;

        function clean(t) { return t.trim().replace(/\s+/g, " "); }
        function topics() {
            return Array.prototype.slice.call(list.querySelectorAll(".cp-combo-opt:not(.cp-combo-add)"));
        }
        function visible() {
            return Array.prototype.slice.call(list.querySelectorAll(".cp-combo-opt:not([hidden])"));
        }
        function findExact(text) {
            return topics().filter(function (o) { return o.dataset.value.toLowerCase() === text.toLowerCase(); })[0];
        }

        function setActive(opt) {
            if (active) active.classList.remove("is-active");
            active = opt || null;
            if (active) {
                active.classList.add("is-active");
                active.scrollIntoView({ block: "nearest" });
                box.setAttribute("aria-activedescendant", active.id);
            } else {
                box.removeAttribute("aria-activedescendant");
            }
        }

        // Tunjuk tajuk yang mengandungi semua perkataan yang ditaip
        function filter(text) {
            var q = clean(text);
            var words = q.toLowerCase().split(" ");
            topics().forEach(function (o) {
                var v = o.dataset.value.toLowerCase();
                o.hidden = !words.every(function (w) { return v.indexOf(w) !== -1; });
                o.setAttribute("aria-selected", String(hidden.value !== "" && o.dataset.value === hidden.value));
            });
            // Sembunyikan tajuk kumpulan yang kosong
            list.querySelectorAll(".cp-combo-group").forEach(function (g) {
                var n = g.nextElementSibling, any = false;
                while (n && !n.classList.contains("cp-combo-group") && n !== addOpt) {
                    if (!n.hidden) any = true;
                    n = n.nextElementSibling;
                }
                g.hidden = !any;
            });
            addOpt.hidden = q === "" || !!findExact(q);
            addOpt.dataset.value = q;
            addOpt.textContent = '<%= Lang.t(request, "Add", "Tambah") %> "' + q + '"';
        }

        function open(text) {
            filter(text);
            list.hidden = false;
            box.setAttribute("aria-expanded", "true");
            var selected = list.querySelector('[aria-selected="true"]:not([hidden])');
            setActive(selected || (text ? visible()[0] : null));
        }

        function close() {
            list.hidden = true;
            box.setAttribute("aria-expanded", "false");
            setActive(null);
        }

        function choose(value) {
            hidden.value = value;
            box.value = value;
            msg.textContent = "";
            root.classList.remove("is-bad");
            formDirty = true;
            // Tajuk baharu: masukkan ke dalam senarai supaya boleh dipilih semula
            if (!findExact(value)) {
                var li = document.createElement("li");
                li.className = "cp-combo-opt";
                li.setAttribute("role", "option");
                li.id = fid + "Opt" + topics().length;
                li.dataset.value = value;
                li.textContent = value;
                list.insertBefore(li, addOpt);
            }
            close();
        }

        box.addEventListener("focus", function () { box.select(); });
        box.addEventListener("click", function () { if (list.hidden) open(hidden.value ? "" : box.value); });
        box.addEventListener("input", function () {
            hidden.value = "";      // belum disahkan sehingga dipilih atau ditambah
            msg.textContent = "";
            root.classList.remove("is-bad");
            formDirty = true;
            open(box.value);
        });
        box.addEventListener("keydown", function (e) {
            if (e.key === "ArrowDown" || e.key === "ArrowUp") {
                e.preventDefault();
                if (list.hidden) { open(hidden.value ? "" : box.value); return; }
                var opts = visible();
                if (opts.length === 0) return;
                var i = opts.indexOf(active) + (e.key === "ArrowDown" ? 1 : -1);
                setActive(opts[i < 0 ? opts.length - 1 : i % opts.length]);
            } else if (e.key === "Enter") {
                e.preventDefault();     // jangan hantar borang
                if (!list.hidden && active) choose(active.dataset.value);
                else if (list.hidden) open(hidden.value ? "" : box.value);
            } else if (e.key === "Escape") {
                close();
            }
        });
        box.addEventListener("blur", function () {
            close();
            var text = clean(box.value);
            if (hidden.value || text === "") return;
            var same = findExact(text);
            if (same) choose(same.dataset.value);
            else showComboError(fid);
        });

        // mousedown: elak kotak hilang fokus sebelum pilihan diklik
        list.addEventListener("mousedown", function (e) { e.preventDefault(); });
        list.addEventListener("click", function (e) {
            var opt = e.target.closest(".cp-combo-opt");
            if (opt) choose(opt.dataset.value);
        });
        var arrow = root.querySelector(".cp-combo-arrow");
        arrow.addEventListener("mousedown", function (e) { e.preventDefault(); });
        arrow.addEventListener("click", function () {
            if (!list.hidden) { close(); return; }
            box.focus();
            open(hidden.value ? "" : box.value);
        });
    }

    function showComboError(fid) {
        var text = document.getElementById(fid + "Box").value.trim();
        document.getElementById(fid + "Msg").textContent = text === ""
            ? "<%= Lang.t(request, "Please choose or type a topic.", "Sila pilih atau taip tajuk.") %>"
            : "<%= Lang.t(request, "This topic is not added yet. Click the box, then press Add or choose from the list.", "Tajuk ini belum ditambah. Klik kotak, kemudian tekan Tambah atau pilih dari senarai.") %>";
        document.querySelector('.cp-combo[data-fid="' + fid + '"]').classList.add("is-bad");
    }

    // ---------- Hadir / tidak hadir ----------
    function onPresentChange(sid) {
        var row = document.getElementById("row_" + sid);
        var present = isPresent(sid);
        row.classList.toggle("is-absent", !present);
        row.querySelectorAll('input[type="radio"]').forEach(function (r) { r.disabled = !present; });
        var notes = document.getElementById("notes_" + sid);
        notes.querySelectorAll("textarea").forEach(function (t) { t.disabled = !present; });
        if (!present) notes.hidden = true;
        document.getElementById("noteBtn_" + sid).disabled = !present;
        formDirty = true;
        updateSummary();
    }

    // ---------- Langkah 1 -> 2 -> 3 ----------
    var step = 1;
    var TOPIC_IDS = ["readingTopic", "writingTopic", "countingTopic"];

    function presentIds() {
        return allRows().map(function (row) { return row.dataset.sid; }).filter(isPresent);
    }

    // Tadika cuti Sabtu dan Ahad. Rekod lama yang tarikhnya tidak diubah masih boleh disunting.
    function checkSchoolDay() {
        var value = document.getElementById("progressDate").value;
        var p = value.split("-");
        var day = new Date(parseInt(p[0], 10), parseInt(p[1], 10) - 1, parseInt(p[2], 10)).getDay();
        var weekend = (day === 0 || day === 6) && !(IS_EDIT && value === EDIT_DATE);
        var hint = document.getElementById("dateHint");
        hint.classList.toggle("is-bad", weekend);
        hint.textContent = weekend
            ? "<%= Lang.t(request, "This date is a", "Tarikh ini hari") %> " + (day === 6 ? "<%= Lang.t(request, "Saturday", "Sabtu") %>" : "<%= Lang.t(request, "Sunday", "Ahad") %>") + "<%= Lang.t(request, ", the kindergarten is closed. Choose Monday to Friday.", ", tadika cuti. Pilih Isnin hingga Jumaat.") %>"
            : "<%= Lang.t(request, "Monday to Friday only", "Isnin hingga Jumaat sahaja") %>";
        return !weekend;
    }

    // Langkah 1: tarikh dan ketiga-tiga tajuk mesti diisi
    function checkStep1() {
        var dateEl = document.getElementById("progressDate");
        if (!dateEl.value) {
            showStep(1);
            dateEl.focus();
            alert("<%= Lang.t(request, "Please choose the assessment date.", "Sila pilih tarikh penilaian.") %>");
            return false;
        }
        if (!checkSchoolDay()) {
            showStep(1);
            dateEl.focus();
            return false;
        }
        var empty = TOPIC_IDS.filter(function (fid) { return document.getElementById(fid).value.trim() === ""; });
        if (empty.length > 0) {
            showStep(1);
            empty.forEach(showComboError);
            document.getElementById(empty[0] + "Box").focus();
            return false;
        }
        return true;
    }

    // Langkah 2: semua murid yang hadir mesti ada skala bagi ketiga-tiga bidang
    function checkStep2() {
        var ids = presentIds();
        if (ids.length === 0) {
            showStep(2);
            alert("<%= Lang.t(request, "No students to save. Mark at least one student as present.", "Tiada murid untuk disimpan. Tandakan sekurang-kurangnya seorang murid sebagai hadir.") %>");
            return false;
        }
        var missing = ids.filter(function (sid) { return !isRated(sid); });
        if (missing.length > 0) {
            showStep(2);
            allRows().forEach(function (row) {
                row.classList.toggle("is-missing", missing.indexOf(row.dataset.sid) !== -1);
            });
            document.getElementById("row_" + missing[0]).scrollIntoView({ behavior: "smooth", block: "center" });
            alert(countPupils(missing.length) + "<%= Lang.t(request, " not fully assessed yet (marked in yellow). ", " belum lengkap dinilai (ditanda kuning). ") %>" +
                  "<%= Lang.t(request, "Choose one number for Reading, Writing and Counting for each student", "Pilih satu nombor bagi Membaca, Menulis dan Mengira untuk setiap murid") %>" +
                  (IS_EDIT ? "." : "<%= Lang.t(request, ", or untick Present if the student is absent.", ", atau buang tanda Hadir jika murid tidak hadir.") %>"));
            return false;
        }
        return true;
    }

    // Boleh undur bila-bila masa. Untuk maju, langkah sebelumnya mesti lengkap.
    function goStep(n) {
        if (n < 1 || n > 3 || n === step) return;
        if (n > 1 && allRows().length === 0) return;
        if (n > 1 && !checkStep1()) return;
        if (n > 2 && !checkStep2()) return;
        if (n === 3) buildReview();
        showStep(n);
        document.querySelector(".cp-steps").scrollIntoView({ block: "start" });
    }

    function showStep(n) {
        step = n;
        for (var i = 1; i <= 3; i++) {
            document.getElementById("panel" + i).hidden = i !== n;
            var b = document.getElementById("stepBtn" + i);
            b.classList.toggle("is-current", i === n);
            b.classList.toggle("is-done", i < n);
            if (i === n) b.setAttribute("aria-current", "step"); else b.removeAttribute("aria-current");
        }
        if (!document.getElementById("saveBtn")) return;   // kelas tiada murid
        document.getElementById("cancelBtn").hidden = n !== 1;
        document.getElementById("prevBtn").hidden = n === 1;
        document.getElementById("nextBtn").hidden = n === 3;
        document.getElementById("nextBtn").textContent = n === 1 ? "<%= Lang.t(request, "Next: Assess students", "Seterusnya: Nilai murid") %>" : "<%= Lang.t(request, "Next: Review", "Seterusnya: Semak") %>";
        document.getElementById("saveBtn").hidden = n !== 3;
        updateSummary();
    }

    // ---------- Langkah 3: bina jadual semakan ----------
    function buildReview() {
        var d = document.getElementById("progressDate").value.split("-");
        document.getElementById("rvDate").textContent = d[2] + "/" + d[1] + "/" + d[0];
        document.getElementById("rvReading").textContent = document.getElementById("readingTopic").value;
        document.getElementById("rvWriting").textContent = document.getElementById("writingTopic").value;
        document.getElementById("rvCounting").textContent = document.getElementById("countingTopic").value;

        var body = document.getElementById("rvRows");
        body.innerHTML = "";
        allRows().forEach(function (row) {
            var sid = row.dataset.sid;
            var tr = document.createElement("tr");
            var name = document.createElement("td");
            name.className = "cp-pupil-name";
            name.textContent = row.dataset.name;
            tr.appendChild(name);

            if (!isPresent(sid)) {
                var absent = document.createElement("td");
                absent.colSpan = 4;
                absent.className = "cp-review-absent";
                absent.textContent = "<%= Lang.t(request, "Absent, not saved", "Tidak hadir, tidak disimpan") %>";
                tr.appendChild(absent);
                body.appendChild(tr);
                return;
            }

            var low = false;
            ["read", "write", "count"].forEach(function (dk) {
                var v = getScale(dk, sid);
                var td = document.createElement("td");
                var chip = document.createElement("span");
                chip.className = "cp-score" + (v < 4 ? " low" : "");
                chip.textContent = v;
                td.appendChild(chip);
                tr.appendChild(td);
                if (v < 4) low = true;
            });
            if (low) {
                tr.className = "is-low-review";
                var tag = document.createElement("div");
                tag.className = "cp-low-tag";
                tag.textContent = "<%= Lang.t(request, "Needs attention", "Perlu dipantau") %>";
                name.appendChild(tag);
            }

            var note = document.createElement("td");
            note.className = "cp-review-note";
            [["readC_", "<%= Lang.t(request, "Reading", "Membaca") %>"], ["writeC_", "<%= Lang.t(request, "Writing", "Menulis") %>"], ["countC_", "<%= Lang.t(request, "Counting", "Mengira") %>"], ["home_", "<%= Lang.t(request, "At home", "Di rumah") %>"]].forEach(function (p) {
                var text = document.getElementById(p[0] + sid).value.trim();
                if (!text) return;
                var line = document.createElement("div");
                var label = document.createElement("strong");
                label.textContent = p[1] + ": ";
                line.appendChild(label);
                line.appendChild(document.createTextNode(text));
                note.appendChild(line);
            });
            if (!note.firstChild) note.textContent = "-";
            tr.appendChild(note);
            body.appendChild(tr);
        });
    }

    // ---------- Komen ----------
    function toggleNotes(sid) {
        var n = document.getElementById("notes_" + sid);
        n.hidden = !n.hidden;
        if (!n.hidden) {
            var first = n.querySelector("textarea");
            if (first) first.focus();
        }
    }

    function markNote(sid) {
        formDirty = true;
        var n = document.getElementById("notes_" + sid);
        var hasText = Array.prototype.some.call(n.querySelectorAll("textarea"), function (t) { return t.value.trim() !== ""; });
        var btn = document.getElementById("noteBtn_" + sid);
        btn.classList.toggle("has-note", hasText);
        btn.querySelector("span").textContent = hasText ? "<%= Lang.t(request, "Has comment", "Ada komen") %>" : "<%= Lang.t(request, "Add", "Tambah") %>";
    }

    // ---------- Amaran: murid sudah dinilai dalam minggu yang sama ----------
    function mondayOf(iso) {
        if (!iso) return null;
        var p = iso.split("-");
        var d = new Date(parseInt(p[0], 10), parseInt(p[1], 10) - 1, parseInt(p[2], 10));
        if (isNaN(d.getTime())) return null;
        var day = d.getDay();
        d.setDate(d.getDate() + (day === 0 ? -6 : 1 - day));
        return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate();
    }

    function refreshWeekChecks() {
        var chosen = document.getElementById("progressDate").value;
        var week = mondayOf(chosen);
        allRows().forEach(function (row) {
            var sid = row.dataset.sid;
            var warn = document.getElementById("weekWarn_" + sid);
            var dates = (existingDates[sid] || []).filter(function (d) {
                if (IS_EDIT && d === EDIT_DATE) return false;
                return mondayOf(d) === week;
            });
            if (dates.length > 0) {
                warn.innerHTML = "<%= Lang.t(request, "Already assessed this week.", "Sudah dinilai minggu ini.") %> " +
                    "<a href='" + CTX + "/createProgress.jsp?studentId=" + sid + "&reportDate=" + dates[0] + "'><%= Lang.t(request, "Edit that record", "Ubah rekod itu") %></a>";
            } else {
                warn.innerHTML = "";
            }
        });
        updateSummary();
    }

    // ---------- Ringkasan di bar bawah ----------
    function updateSummary() {
        var save = 0, absent = 0, below = [], dup = 0, pending = 0;
        allRows().forEach(function (row) {
            var sid = row.dataset.sid;
            if (!isPresent(sid)) { absent++; row.classList.remove("is-missing", "is-low"); return; }
            save++;
            // 0 = belum dipilih; tidak dikira sebagai di bawah sasaran
            var low = ["read", "write", "count"].some(function (dk) { var v = getScale(dk, sid); return v > 0 && v < 4; });
            if (low) below.push(row.dataset.name);
            row.classList.toggle("is-low", low);   // latar merah pudar: perlu dipantau
            var done = isRated(sid);
            if (!done) pending++;
            else row.classList.remove("is-missing");
            if (document.getElementById("weekWarn_" + sid).innerHTML !== "") dup++;
        });

        var parts = ["<strong>" + countPupils(save) + "</strong><%= Lang.t(request, " to be saved", " akan disimpan") %>"];
        if (absent > 0) parts.push(absent + " <%= Lang.t(request, "absent", "tidak hadir") %>");
        if (pending > 0) parts.push("<span class='cp-pending-text'>" + countPupils(pending) + "<%= Lang.t(request, " not fully assessed", " belum lengkap dinilai") %></span>");
        if (below.length > 0) parts.push("<span class='cp-low-text'>" + below.length + "<%= Lang.t(request, " below target", " di bawah sasaran") %></span><%= Lang.t(request, " (parents notified)", " (ibu bapa dimaklumkan)") %>");
        if (dup > 0) parts.push("<span class='cp-warn-text'>" + dup + "<%= Lang.t(request, " already assessed this week", " sudah ada rekod minggu ini") %></span>");
        var el = document.getElementById("summaryText");
        if (el) el.innerHTML = step === 1 ? "<%= Lang.t(request, "Step 1 of 3", "Langkah 1 daripada 3") %>" : parts.join(" &middot; ");
        document.getElementById("stepInfo2").textContent = (save - pending) + "<%= Lang.t(request, " of ", " daripada ") %>" + countPupils(save) + "<%= Lang.t(request, " assessed", " dinilai") %>";

        var lbl = document.getElementById("saveBtnLabel");
        if (lbl) lbl.textContent = IS_EDIT ? "<%= Lang.t(request, "Save changes", "Simpan perubahan") %>" : ("<%= Lang.t(request, "Save ", "Simpan ") %>" + countRecords(save));
        var btn = document.getElementById("saveBtn");
        if (btn) btn.disabled = save === 0;
    }

    // ---------- Sebelum hantar ----------
    function beforeSubmit() {
        // Tekan Enter pada langkah 1 atau 2 = pergi ke langkah seterusnya, bukan simpan
        if (step !== 3) {
            goStep(step + 1);
            return false;
        }
        if (!checkStep1() || !checkStep2()) return false;
        var ids = presentIds();
        var dup = ids.filter(function (sid) { return document.getElementById("weekWarn_" + sid).innerHTML !== ""; });
        if (!IS_EDIT && dup.length > 0) {
            if (!confirm(countPupils(dup.length) + "<%= Lang.t(request, " already assessed this week. A new record will also be added. Continue?", " sudah ada rekod untuk minggu ini. Rekod baharu akan ditambah juga. Teruskan?") %>")) {
                return false;
            }
        }
        document.getElementById("studentIDsInput").value = ids.join(",");
        formDirty = false;
        document.getElementById("saveBtn").disabled = true;
        document.getElementById("saveBtnLabel").textContent = "<%= Lang.t(request, "Saving...", "Sedang menyimpan...") %>";
        return true;
    }

    document.addEventListener("DOMContentLoaded", function () {
        document.querySelectorAll(".cp-row input, .cp-note-row textarea").forEach(function (el) {
            el.addEventListener("change", function () { formDirty = true; });
        });
        document.querySelectorAll(".cp-combo").forEach(setupCombo);
        allRows().forEach(function (row) { markNote(row.dataset.sid); });
        formDirty = false;
        refreshWeekChecks();
        showStep(IS_EDIT && allRows().length > 0 ? 2 : 1);   // mod ubah: terus ke penilaian
    });

    window.addEventListener("beforeunload", function (e) {
        if (formDirty) { e.preventDefault(); e.returnValue = ""; }
    });
</script>

<jsp:include page="icons.jsp" />
</body>
</html>
