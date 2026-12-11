<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="bean.Student"%>
<%@ page import="bean.LearningProgress"%>
<%@ page import="dao.LearningProgressDAO"%>
<%@ page import="util.DatabaseConnection"%>
<%@ page import="util.IconUtil"%>
<%@ page import="java.sql.*"%>
<%@ page import="java.util.*"%>

<%!
    private String escJs(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\r", "")
                .replace("\n", "\\n");
    }
%>

<%
    List<Student> oracleStudents = new ArrayList<>();
    Set<String> oracleClasses = new LinkedHashSet<>();
    Map<Integer, String> studentClassMap = new HashMap<>();
    Map<Integer, String> parentNameMap = new HashMap<>();
    Map<Integer, List<String>> studentExistingDates = new HashMap<>();

    int reqStudentId = -1;
    String paramSid = request.getParameter("studentId");
    if (paramSid == null || paramSid.isEmpty()) paramSid = request.getParameter("studentID");
    if (paramSid != null && !paramSid.isEmpty()) {
        try { reqStudentId = Integer.parseInt(paramSid); } catch (Exception ignored) {}
    }

    String editReportDate = request.getParameter("reportDate");
    boolean isEditMode = (editReportDate != null && !editReportDate.trim().isEmpty());

    LearningProgress editRec = null;
    String savedHomeRec = "";
    String savedAssessor = "";

    Student initialStudent = null;

    try (Connection conn = DatabaseConnection.getConnection()) {
        if (conn != null) {
            String sql = "SELECT s.studentID, s.studentName, s.studentAge, s.classID, s.parentID, c.className, p.parentName " +
                         "FROM STUDENT s " +
                         "LEFT JOIN CLASS c ON s.classID = c.classID " +
                         "LEFT JOIN PARENT p ON s.parentID = p.parentID " +
                         "ORDER BY c.className ASC, s.studentName ASC";
            try (PreparedStatement ps = conn.prepareStatement(sql);
                 ResultSet rs = ps.executeQuery()) {

                while (rs.next()) {
                    Student st = new Student();
                    int sid = rs.getInt("studentID");
                    st.setStudentID(sid);
                    st.setStudentName(rs.getString("studentName"));
                    st.setStudentAge(rs.getInt("studentAge"));
                    st.setClassID(rs.getInt("classID"));
                    st.setParentID(rs.getInt("parentID"));

                    String sclass = rs.getString("className");
                    if (sclass == null || sclass.trim().isEmpty()) {
                        sclass = "Kindergarten 5B";
                    } else {
                        sclass = sclass.trim();
                    }
                    studentClassMap.put(sid, sclass);

                    String pname = rs.getString("parentName");
                    parentNameMap.put(sid, (pname != null && !pname.trim().isEmpty()) ? pname.trim() : "-");

                    oracleStudents.add(st);
                    oracleClasses.add(sclass);
                }
            }

            String sqlDates = "SELECT DISTINCT studentID, TO_CHAR(progressDate, 'YYYY-MM-DD') AS pDate " +
                              "FROM LEARNINGPROGRESS " +
                              "WHERE progressDate IS NOT NULL " +
                              "ORDER BY pDate DESC";
            try (PreparedStatement psDates = conn.prepareStatement(sqlDates);
                 ResultSet rsDates = psDates.executeQuery()) {
                while (rsDates.next()) {
                    int sid = rsDates.getInt("studentID");
                    String pDate = rsDates.getString("pDate");
                    studentExistingDates.computeIfAbsent(sid, k -> new ArrayList<>()).add(pDate);
                }
            }

            initialStudent = oracleStudents.isEmpty() ? null : oracleStudents.get(0);
            if (reqStudentId != -1) {
                for (Student st : oracleStudents) {
                    if (st.getStudentID() == reqStudentId) {
                        initialStudent = st;
                        break;
                    }
                }
            }

            int targetStudentId = (initialStudent != null) ? initialStudent.getStudentID() : 1;

            if (isEditMode && targetStudentId > 0) {
                String searchDate = editReportDate.trim();
                if (searchDate.matches("\\d{4}-\\d{2}-\\d{2}")) {
                    String[] p = searchDate.split("-");
                    searchDate = p[2] + "-" + p[1] + "-" + p[0];
                }

                LearningProgressDAO editDao = new LearningProgressDAO();
                List<LearningProgress> oldRecs = editDao.getRecordsByStudentAndDate(targetStudentId, searchDate);
                if (!oldRecs.isEmpty()) {
                    editRec = oldRecs.get(0);
                    if (editRec.getHomeRecommendation() != null) {
                        savedHomeRec = editRec.getHomeRecommendation();
                    }

                    if (editRec.getTeacherID() > 0) {
                        try (PreparedStatement psT = conn.prepareStatement("SELECT teacherName FROM TEACHER WHERE teacherID = ?")) {
                            psT.setInt(1, editRec.getTeacherID());
                            try (ResultSet rsT = psT.executeQuery()) {
                                if (rsT.next() && rsT.getString("teacherName") != null) {
                                    savedAssessor = rsT.getString("teacherName");
                                }
                            }
                        }
                    }
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }

    if (initialStudent == null) {
        initialStudent = new Student();
        initialStudent.setStudentID(301);
        initialStudent.setStudentName("Leo Vance");
        initialStudent.setStudentAge(5);
        initialStudent.setClassID(1);
        studentClassMap.put(301, "Kindergarten 5B");
        oracleClasses.add("Kindergarten 5B");
        oracleStudents.add(initialStudent);
    }

    int initialStudentId = initialStudent.getStudentID();
    String paramClassName = request.getParameter("className");
    String defaultTeacherClass = !oracleClasses.isEmpty() ? oracleClasses.iterator().next() : "";

    String initialClass;
    if (paramClassName != null && !paramClassName.trim().isEmpty() && oracleClasses.contains(paramClassName.trim())) {
        // 1. Jika guru klik "+ Create Progress" dari kelas tertentu di learningProgress.jsp
        initialClass = paramClassName.trim();
    } else if (studentClassMap.containsKey(initialStudentId)) {
        // 2. Jika datang dengan parameter studentId, ikut kelas murid tersebut
        initialClass = studentClassMap.get(initialStudentId);
    } else {
        // 3. Default terus ikut kelas pertama guru yang bertugas
        initialClass = defaultTeacherClass;
    }
    int initialAge = initialStudent.getStudentAge();
    String initialParent = parentNameMap.getOrDefault(initialStudentId, "-");

    String todayDate = new java.text.SimpleDateFormat("yyyy-MM-dd").format(new java.util.Date());
    String formDateVal = isEditMode ? editReportDate.trim() : todayDate;

    String defaultAssessor = (session.getAttribute("teacherName") != null && !session.getAttribute("teacherName").toString().isEmpty())
            ? session.getAttribute("teacherName").toString()
            : ((session.getAttribute("userName") != null && !session.getAttribute("userName").toString().isEmpty())
                ? session.getAttribute("userName").toString() : "Clara Davis");
    String formAssessorVal = (isEditMode && !savedAssessor.isEmpty()) ? savedAssessor : defaultAssessor;

    String readTopicVal = (editRec != null && editRec.getReadingTopic() != null && !editRec.getReadingTopic().isEmpty())
            ? editRec.getReadingTopic() : "Penguasaan Fonik & Pengecaman Bunyi Huruf (Phonics)";
    String writeTopicVal = (editRec != null && editRec.getWritingTopic() != null && !editRec.getWritingTopic().isEmpty())
            ? editRec.getWritingTopic() : "Kawalan Motor Halus & Genggaman Pensel (Tripod Grip)";
    String countTopicVal = (editRec != null && editRec.getCountingTopic() != null && !editRec.getCountingTopic().isEmpty())
            ? editRec.getCountingTopic() : "Pengecaman Nombor & Pembilangan Objek (1-30)";

    String readNotesVal = (editRec != null && editRec.getReadingComment() != null) ? editRec.getReadingComment() : "";
    String writeNotesVal = (editRec != null && editRec.getWritingComment() != null) ? editRec.getWritingComment() : "";
    String countNotesVal = (editRec != null && editRec.getCountingComment() != null) ? editRec.getCountingComment() : "";

    int readScaleVal = (editRec != null && editRec.getReadingRating() > 0) ? editRec.getReadingRating() : 4;
    int writeScaleVal = (editRec != null && editRec.getWritingRating() > 0) ? editRec.getWritingRating() : 4;
    int countScaleVal = (editRec != null && editRec.getCountingRating() > 0) ? editRec.getCountingRating() : 4;

    int editProgressIdVal = (editRec != null) ? editRec.getProgressID() : 0;

    String[] statusNames = {"", "BERMULA", "ASAS", "MEMBANGUN", "MAHIR", "CEMERLANG"};

    request.setAttribute("oracleStudents", oracleStudents);
    request.setAttribute("oracleClasses", oracleClasses);
    request.setAttribute("studentClassMap", studentClassMap);
    request.setAttribute("parentNameMap", parentNameMap);
    request.setAttribute("initialClass", initialClass);
    request.setAttribute("initialStudentId", initialStudentId);
    request.setAttribute("initialAge", initialAge);
    request.setAttribute("initialParent", initialParent);
%>

<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= isEditMode ? "Kemas Kini Rekod Pentaksiran" : "Penilaian Mingguan 3M" %> - Keedsflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/createProgress.css?v=11">
</head>
<body>

<div class="app-layout">

    <!-- 1. SIDEBAR INCLUDE -->
    <aside class="app-sidebar-wrapper">
        <% request.setAttribute("activeTab", "progress"); %>
        <jsp:include page="sidebar.jsp" />
    </aside>

    <!-- 2. MAIN APPLICATION WRAPPER -->
    <main class="app-main-wrapper">

        <!-- HEADER INCLUDE -->
        <div class="app-header-wrapper">
            <jsp:include page="header.jsp" />
        </div>

        <!-- MAIN BODY CONTENT AREA -->
        <div class="app-content-body">
            <div class="nb-wrapper">

                <!-- TOP HEADER CARD -->
                <div class="demo-header-card">
                    <div class="demo-header-left">
                        <a href="${pageContext.request.contextPath}/ProgressServlet?studentId=${initialStudentId}" class="btn-back-pill">
                            <%= IconUtil.icon("ArrowLeft", "icon-xs") %>
                            <span>Kembali</span>
                        </a>

                        <div class="demo-header-divider"></div>

                        <div class="demo-title-block">
                            <div class="demo-badges-row">
                                <span class="demo-sub-pill" id="topHeaderSubPill">
                                    <%= isEditMode ? "MOD KEMAS KINI REKOD PENTAKSIRAN" : "PENILAIAN MINGGUAN 3M • " + initialClass.toUpperCase() %>
                                </span>
                            </div>
                            <h1 class="demo-main-title" id="topHeaderMainTitle">
                                <%= isEditMode ? "Kemas Kini Rekod Pentaksiran (" + editReportDate.trim() + ")" : "Borang Pentaksiran Bersepadu (Membaca, Menulis & Mengira)" %>
                            </h1>
                        </div>
                    </div>

                    <div class="demo-assessor-tag">
                        Penilai: <strong><%= formAssessorVal %></strong>
                    </div>
                </div>

                <!-- ASSESSMENT ENTRY MODE SELECTOR CARD -->
                <% if (!isEditMode) { %>
                <div class="entry-mode-card">
                    <div>
                        <div style="font-size: 0.68rem; font-weight: 900; text-transform: uppercase; color: #7C3AED; letter-spacing: 0.5px;">
                            MOD KEMASUKAN PENILAIAN
                        </div>
                        <div id="entryModeSubtitle" style="font-size: 0.8rem; font-weight: 600; color: #475569; margin-top: 3px;">
                            1) Kelas &amp; tajuk &rarr; 2) Nilai kelas (Sama / Berbeza / Tiada) &rarr; 3) Murid berbeza &rarr; 4) Semak dan simpan.
                        </div>
                    </div>

                    <div class="mode-switch-group">
                        <button type="button" class="mode-switch-btn active" id="btnModeBatch" onclick="switchFormMode('batch')">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
                            <span>Seluruh kelas</span>
                        </button>
                        <button type="button" class="mode-switch-btn" id="btnModeIndividual" onclick="switchFormMode('individual')">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
                            <span>Seorang murid</span>
                        </button>
                    </div>
                </div>
                <% } %>

                <!-- ======================================================================
                     MOD A: SELURUH KELAS (WHOLE CLASS BATCH)
                     ====================================================================== -->
                <% if (!isEditMode) { %>
                <form action="${pageContext.request.contextPath}/createProgress" method="POST" id="batchProgressForm" onsubmit="return prepareBatchSubmission()">
                    <input type="hidden" name="submissionMode" value="batch">
                    <input type="hidden" name="includedStudentIDs" id="includedStudentIDsInput" value="">
                    <input type="hidden" name="excludedSectionCount" id="excludedSectionCountInput" value="0">

                    <!-- 4-STEP WIZARD BAR -->
                    <div class="step-wizard-grid" id="batchWizardBar">
                        <button type="button" class="step-pill-btn active" id="bStepTab1" onclick="goToBatchStep(1)">
                            <span class="step-num-circle" id="bStepCircle1">1</span>
                            <div>
                                <div class="step-pill-title">Kelas dan tajuk</div>
                                <div class="step-pill-sub" id="wizStep1Sub"><%= initialClass %> • Tajuk 3M</div>
                            </div>
                        </button>

                        <button type="button" class="step-pill-btn" id="bStepTab2" onclick="goToBatchStep(2)">
                            <span class="step-num-circle" id="bStepCircle2">2</span>
                            <div>
                                <div class="step-pill-title">Nilai kelas</div>
                                <div class="step-pill-sub" id="wizStep2Sub">Satu nilai untuk semua murid</div>
                            </div>
                        </button>

                        <button type="button" class="step-pill-btn skippable" id="bStepTab3" onclick="goToBatchStep(3)">
                            <span class="step-num-circle" id="bStepCircle3">3</span>
                            <div>
                                <div class="step-pill-title">Murid berbeza</div>
                                <div class="step-pill-sub" id="wizStep3Sub">Jika ada • boleh dilangkau</div>
                            </div>
                        </button>

                        <button type="button" class="step-pill-btn" id="bStepTab4" onclick="goToBatchStep(4)">
                            <span class="step-num-circle" id="bStepCircle4">4</span>
                            <div>
                                <div class="step-pill-title">Semak dan simpan</div>
                                <div class="step-pill-sub" id="wizStep4Sub">Sebelum hantar ke ibu bapa</div>
                            </div>
                        </button>
                    </div>

                    <!-- ==================================================================
                         LANGKAH 1: KELAS, MINGGU DAN TAJUK
                         ================================================================== -->
                    <div class="step-panel active" id="batchPanel1">

                        <!-- KAD 1A: KELAS DAN MINGGU -->
                        <div class="nb-card">
                            <div style="display: flex; align-items: center; gap: 10px;">
                                <span class="nb-badge badge-yellow">LANGKAH 1</span>
                                <h2 style="font-size: 1.15rem; font-weight: 900;">Kelas dan minggu</h2>
                            </div>

                            <div class="demo-class-week-grid">
                                <div>
                                    <label for="batchClassSelect" class="demo-field-label">KELAS</label>
                                    <select id="batchClassSelect" class="nb-select" onchange="loadBatchClassPupils()">
                                        <c:forEach var="cls" items="${oracleClasses}">
                                            <option value="${cls}" ${cls == initialClass ? 'selected' : ''}>${cls}</option>
                                        </c:forEach>
                                    </select>
                                </div>

                                <div>
                                    <label for="batchProgressDate" class="demo-field-label">MINGGU &amp; TARIKH PENILAIAN</label>
                                    <div class="week-nav-group">
                                        <button type="button" class="week-arrow-btn" onclick="shiftBatchWeek(-7)" title="Minggu Sebelumnya">&lt;</button>
                                        <div class="week-display-box">
                                            <%= IconUtil.icon("Calendar", "icon-xs") %>
                                            <span id="batchWeekLabelText">Tarikh: <%= todayDate %></span>
                                            <input type="date" name="batchProgressDate" id="batchProgressDate" value="<%= todayDate %>" onchange="updateBatchWeekDisplay()" required>
                                        </div>
                                        <button type="button" class="week-arrow-btn" onclick="shiftBatchWeek(7)" title="Minggu Seterusnya">&gt;</button>
                                    </div>
                                </div>

                                <div>
                                    <label class="demo-field-label">PENILAI</label>
                                    <div class="assessor-dashed-box">
                                        <strong><%= formAssessorVal %></strong>
                                        <span>daripada akaun anda</span>
                                    </div>
                                </div>
                            </div>
                        </div>

                        <!-- KAD 1B: TAJUK YANG DIAJAR MINGGU INI -->
                        <div class="nb-card">
                            <div>
                                <div style="display: flex; align-items: center; gap: 10px;">
                                    <span class="nb-badge badge-yellow">LANGKAH 1</span>
                                    <h2 style="font-size: 1.15rem; font-weight: 900;">Tajuk yang diajar minggu ini</h2>
                                </div>
                                <p style="font-size: 0.78rem; color: #64748B; font-weight: 600; margin-top: 4px;">
                                    Tajuk dikongsi untuk semua murid dalam kelas, termasuk yang dinilai berbeza. Pilih satu tajuk bagi setiap domain.
                                </p>
                            </div>

                            <div class="demo-topic-rows">

                                <!-- BARIS 1: MEMBACA -->
                                <div class="demo-topic-row-card" id="rowCardReading">
                                    <div class="demo-topic-row-left">
                                        <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap;">
                                            <span class="nb-badge badge-yellow">
                                                <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                                <span>MEMBACA</span>
                                            </span>
                                            <span class="nb-badge badge-success" id="statusPillReading">&#10003; TAJUK DIPILIH</span>
                                        </div>
                                        <label for="batchReadingTopic" style="font-size: 0.78rem; font-weight: 900;">Tajuk Membaca <span style="color:red;">*</span></label>
                                        <div class="topic-search-wrap">
                                            <span class="topic-search-icon">
                                                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>
                                            </span>
                                            <input type="text" name="batchReadingTopic" id="batchReadingTopic" class="topic-search-input"
                                                   value="Penguasaan Fonik & Pengecaman Bunyi Huruf (Phonics)"
                                                   placeholder="Cari atau pilih tajuk Membaca..."
                                                   oninput="handleTopicInputChange('Reading')" required>
                                            <button type="button" class="topic-clear-btn" title="Kosongkan tajuk" onclick="clearBatchTopic('Reading')">&times;</button>
                                        </div>
                                    </div>

                                    <div class="demo-topic-row-right">
                                        <div style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; letter-spacing: 0.4px;">CADANGAN TAJUK</div>
                                        <div class="preset-pills-wrap" id="presetsWrapReading">
                                            <button type="button" class="preset-pill-btn selected"
                                                    data-topic="Penguasaan Fonik & Pengecaman Bunyi Huruf (Phonics)"
                                                    onclick="selectPresetTopic('Reading', this)">
                                                <span class="pill-check">&#10003;</span>
                                                <span>Penguasaan Fonik &amp; Pengecaman Bunyi Huruf (Phonics)</span>
                                            </button>
                                            <button type="button" class="preset-pill-btn"
                                                    data-topic="Kelancaran Membaca & Pemahaman Teks Bergambar"
                                                    onclick="selectPresetTopic('Reading', this)">
                                                <span class="pill-check">&#10003;</span>
                                                <span>Kelancaran Membaca &amp; Pemahaman Teks Bergambar</span>
                                            </button>
                                            <button type="button" class="preset-custom-btn" onclick="focusCustomTopic('Reading')">
                                                + Tajuk lain
                                            </button>
                                        </div>
                                    </div>
                                </div>

                                <!-- BARIS 2: MENULIS -->
                                <div class="demo-topic-row-card" id="rowCardWriting">
                                    <div class="demo-topic-row-left">
                                        <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap;">
                                            <span class="nb-badge badge-coral">
                                                <%= IconUtil.icon("PenTool", "icon-xs") %>
                                                <span>MENULIS</span>
                                            </span>
                                            <span class="nb-badge badge-success" id="statusPillWriting">&#10003; TAJUK DIPILIH</span>
                                        </div>
                                        <label for="batchWritingTopic" style="font-size: 0.78rem; font-weight: 900;">Tajuk Menulis <span style="color:red;">*</span></label>
                                        <div class="topic-search-wrap">
                                            <span class="topic-search-icon">
                                                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>
                                            </span>
                                            <input type="text" name="batchWritingTopic" id="batchWritingTopic" class="topic-search-input"
                                                   value="Kawalan Motor Halus & Genggaman Pensel (Tripod Grip)"
                                                   placeholder="Cari atau pilih tajuk Menulis..."
                                                   oninput="handleTopicInputChange('Writing')" required>
                                            <button type="button" class="topic-clear-btn" title="Kosongkan tajuk" onclick="clearBatchTopic('Writing')">&times;</button>
                                        </div>
                                    </div>

                                    <div class="demo-topic-row-right">
                                        <div style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; letter-spacing: 0.4px;">CADANGAN TAJUK</div>
                                        <div class="preset-pills-wrap" id="presetsWrapWriting">
                                            <button type="button" class="preset-pill-btn selected"
                                                    data-topic="Kawalan Motor Halus & Genggaman Pensel (Tripod Grip)"
                                                    onclick="selectPresetTopic('Writing', this)">
                                                <span class="pill-check">&#10003;</span>
                                                <span>Kawalan Motor Halus &amp; Genggaman Pensel (Tripod Grip)</span>
                                            </button>
                                            <button type="button" class="preset-pill-btn"
                                                    data-topic="Pembentukan Huruf & Penulisan Nama Sendiri"
                                                    onclick="selectPresetTopic('Writing', this)">
                                                <span class="pill-check">&#10003;</span>
                                                <span>Pembentukan Huruf &amp; Penulisan Nama Sendiri</span>
                                            </button>
                                            <button type="button" class="preset-custom-btn" onclick="focusCustomTopic('Writing')">
                                                + Tajuk lain
                                            </button>
                                        </div>
                                    </div>
                                </div>

                                <!-- BARIS 3: MENGIRA -->
                                <div class="demo-topic-row-card" id="rowCardCounting">
                                    <div class="demo-topic-row-left">
                                        <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap;">
                                            <span class="nb-badge badge-mint">
                                                <%= IconUtil.icon("Hash", "icon-xs") %>
                                                <span>MENGIRA</span>
                                            </span>
                                            <span class="nb-badge badge-success" id="statusPillCounting">&#10003; TAJUK DIPILIH</span>
                                        </div>
                                        <label for="batchCountingTopic" style="font-size: 0.78rem; font-weight: 900;">Tajuk Mengira <span style="color:red;">*</span></label>
                                        <div class="topic-search-wrap">
                                            <span class="topic-search-icon">
                                                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>
                                            </span>
                                            <input type="text" name="batchCountingTopic" id="batchCountingTopic" class="topic-search-input"
                                                   value="Pengecaman Nombor & Pembilangan Objek (1-30)"
                                                   placeholder="Cari atau pilih tajuk Mengira..."
                                                   oninput="handleTopicInputChange('Counting')" required>
                                            <button type="button" class="topic-clear-btn" title="Kosongkan tajuk" onclick="clearBatchTopic('Counting')">&times;</button>
                                        </div>
                                    </div>

                                    <div class="demo-topic-row-right">
                                        <div style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; letter-spacing: 0.4px;">CADANGAN TAJUK</div>
                                        <div class="preset-pills-wrap" id="presetsWrapCounting">
                                            <button type="button" class="preset-pill-btn selected"
                                                    data-topic="Pengecaman Nombor & Pembilangan Objek (1-30)"
                                                    onclick="selectPresetTopic('Counting', this)">
                                                <span class="pill-check">&#10003;</span>
                                                <span>Pengecaman Nombor &amp; Pembilangan Objek (1-30)</span>
                                            </button>
                                            <button type="button" class="preset-pill-btn"
                                                    data-topic="Operasi Asas Matematik & Pengukuran Bentuk Geometri"
                                                    onclick="selectPresetTopic('Counting', this)">
                                                <span class="pill-check">&#10003;</span>
                                                <span>Operasi Asas Matematik &amp; Pengukuran Bentuk Geometri</span>
                                            </button>
                                            <button type="button" class="preset-custom-btn" onclick="focusCustomTopic('Counting')">
                                                + Tajuk lain
                                            </button>
                                        </div>
                                    </div>
                                </div>

                            </div>
                        </div>
                    </div>

                    <!-- ==================================================================
                         LANGKAH 2: SIAPA IKUT NILAI KELAS + NILAI UNTUK MURID IKUT KELAS
                         ================================================================== -->
                    <div class="step-panel" id="batchPanel2">

                        <!-- KAD 2A: SIAPA IKUT NILAI KELAS? -->
                        <div class="nb-card">
                            <div style="display: flex; justify-content: space-between; align-items: flex-start; flex-wrap: wrap; gap: 10px;">
                                <div>
                                    <div style="display: flex; align-items: center; gap: 10px;">
                                        <span class="nb-badge badge-yellow">LANGKAH 2</span>
                                        <h2 style="font-size: 1.15rem; font-weight: 900;">Siapa ikut nilai kelas?</h2>
                                    </div>
                                    <p style="font-size: 0.78rem; color: #64748B; font-weight: 600; margin-top: 4px;">
                                        Semua murid ikut nilai kelas secara lalai. Tandakan <strong>Berbeza</strong> jika murid perlu dinilai sendiri, atau <strong>Tiada</strong> jika tidak hadir minggu ini.
                                    </p>
                                </div>

                                <div style="display: flex; gap: 6px; flex-wrap: wrap;">
                                    <span class="nb-badge badge-success" id="countBadgeSame">0 SAMA</span>
                                    <span class="nb-badge badge-target" id="countBadgeDiff">0 BERBEZA</span>
                                    <span class="nb-badge" style="background:#F1F5F9; color:#475569; border-color:#94A3B8;" id="countBadgeAbsent">0 TIADA</span>
                                </div>
                            </div>

                            <div class="pupil-status-grid" id="pupilStatusGrid"></div>
                        </div>

                        <!-- KAD 2B: NILAI UNTUK MURID YANG IKUT KELAS -->
                        <div class="nb-card" id="step2UniformCard">
                            <div style="display: flex; justify-content: space-between; align-items: flex-start; flex-wrap: wrap; gap: 10px;">
                                <div>
                                    <div style="display: flex; align-items: center; gap: 10px;">
                                        <span class="nb-badge badge-yellow">LANGKAH 2</span>
                                        <h2 style="font-size: 1.15rem; font-weight: 900;" id="uniformCardHeading">
                                            Nilai untuk 0 murid yang ikut kelas
                                        </h2>
                                    </div>
                                    <p style="font-size: 0.78rem; color: #64748B; font-weight: 600; margin-top: 4px;" id="uniformCardSubtext">
                                        Pilih skala bagi setiap domain. Skala 4 (Mahir) ialah sasaran untuk murid umur <strong id="uniformClassAgeLbl">5</strong> tahun. Skala di bawah sasaran akan mencetuskan makluman kepada ibu bapa.
                                    </p>
                                </div>

                                <button type="button" class="nb-btn" onclick="markAllUniformScale4()" style="border-radius: 999px; padding: 7px 16px; font-size: 0.78rem;">
                                    &#10003; Tanda semua Skala 4
                                </button>
                            </div>

                            <div id="step2EmptySameNotice" style="display: none; margin-top: 14px; background: #FFFBEB; border: 2px solid #F59E0B; border-radius: 14px; padding: 12px 16px; font-size: 0.78rem; font-weight: 700; color: #92400E;">
                                Tiada murid ditandakan <strong>Sama</strong>. Sila teruskan ke <strong>Langkah 3</strong> untuk menilai murid yang berbeza secara individu.
                            </div>

                            <div id="step2RatingRowsWrapper" class="uniform-domain-rows">

                                <!-- BARIS 1: MEMBACA -->
                                <div class="uniform-domain-row">
                                    <div>
                                        <span class="nb-badge badge-yellow">
                                            <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                            <span>MEMBACA</span>
                                        </span>
                                        <div style="font-size: 0.85rem; font-weight: 900; color: var(--border-dark); margin-top: 8px;" id="incReadingTopicPreview"></div>
                                        <div style="margin-top: 8px;">
                                            <span class="nb-badge badge-target" id="targetPillReading">SASARAN UMUR 5: SKALA 4</span>
                                        </div>
                                    </div>

                                    <div>
                                        <input type="hidden" name="incReadingRating" id="inc_reading_scale" value="4">
                                        <div class="scale-card-5grid" id="scaleGridReading">
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('reading', 1, this)"><span class="sc-num">1</span><span class="sc-lbl">Bermula</span></div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('reading', 2, this)"><span class="sc-num">2</span><span class="sc-lbl">Asas</span></div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('reading', 3, this)"><span class="sc-num">3</span><span class="sc-lbl">Membangun</span></div>
                                            <div class="scale-card-btn selected" onclick="selectBatchIncScale('reading', 4, this)">
                                                <span class="sc-target-tag">Sasaran</span>
                                                <span class="sc-num">4</span>
                                                <span class="sc-lbl">Mahir</span>
                                            </div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('reading', 5, this)"><span class="sc-num">5</span><span class="sc-lbl">Cemerlang</span></div>
                                        </div>
                                        <div class="domain-target-banner ok" id="incBannerReading">
                                            &#10003; Mencapai sasaran umur. Tiada makluman dihantar.
                                        </div>
                                    </div>

                                    <div>
                                        <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: block; margin-bottom: 6px;">KOMEN GURU: MEMBACA</label>
                                        <textarea name="incReadingComment" class="nb-textarea" rows="3" placeholder="Komen untuk semua murid yang ikut kelas (pilihan)"></textarea>
                                    </div>
                                </div>

                                <!-- BARIS 2: MENULIS -->
                                <div class="uniform-domain-row">
                                    <div>
                                        <span class="nb-badge badge-coral">
                                            <%= IconUtil.icon("PenTool", "icon-xs") %>
                                            <span>MENULIS</span>
                                        </span>
                                        <div style="font-size: 0.85rem; font-weight: 900; color: var(--border-dark); margin-top: 8px;" id="incWritingTopicPreview"></div>
                                        <div style="margin-top: 8px;">
                                            <span class="nb-badge badge-target" id="targetPillWriting">SASARAN UMUR 5: SKALA 4</span>
                                        </div>
                                    </div>

                                    <div>
                                        <input type="hidden" name="incWritingRating" id="inc_writing_scale" value="4">
                                        <div class="scale-card-5grid" id="scaleGridWriting">
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('writing', 1, this)"><span class="sc-num">1</span><span class="sc-lbl">Bermula</span></div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('writing', 2, this)"><span class="sc-num">2</span><span class="sc-lbl">Asas</span></div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('writing', 3, this)"><span class="sc-num">3</span><span class="sc-lbl">Membangun</span></div>
                                            <div class="scale-card-btn selected" onclick="selectBatchIncScale('writing', 4, this)">
                                                <span class="sc-target-tag">Sasaran</span>
                                                <span class="sc-num">4</span>
                                                <span class="sc-lbl">Mahir</span>
                                            </div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('writing', 5, this)"><span class="sc-num">5</span><span class="sc-lbl">Cemerlang</span></div>
                                        </div>
                                        <div class="domain-target-banner ok" id="incBannerWriting">
                                            &#10003; Mencapai sasaran umur. Tiada makluman dihantar.
                                        </div>
                                    </div>

                                    <div>
                                        <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: block; margin-bottom: 6px;">KOMEN GURU: MENULIS</label>
                                        <textarea name="incWritingComment" class="nb-textarea" rows="3" placeholder="Komen untuk semua murid yang ikut kelas (pilihan)"></textarea>
                                    </div>
                                </div>

                                <!-- BARIS 3: MENGIRA -->
                                <div class="uniform-domain-row">
                                    <div>
                                        <span class="nb-badge badge-mint">
                                            <%= IconUtil.icon("Hash", "icon-xs") %>
                                            <span>MENGIRA</span>
                                        </span>
                                        <div style="font-size: 0.85rem; font-weight: 900; color: var(--border-dark); margin-top: 8px;" id="incCountingTopicPreview"></div>
                                        <div style="margin-top: 8px;">
                                            <span class="nb-badge badge-target" id="targetPillCounting">SASARAN UMUR 5: SKALA 4</span>
                                        </div>
                                    </div>

                                    <div>
                                        <input type="hidden" name="incCountingRating" id="inc_counting_scale" value="4">
                                        <div class="scale-card-5grid" id="scaleGridCounting">
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('counting', 1, this)"><span class="sc-num">1</span><span class="sc-lbl">Bermula</span></div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('counting', 2, this)"><span class="sc-num">2</span><span class="sc-lbl">Asas</span></div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('counting', 3, this)"><span class="sc-num">3</span><span class="sc-lbl">Membangun</span></div>
                                            <div class="scale-card-btn selected" onclick="selectBatchIncScale('counting', 4, this)">
                                                <span class="sc-target-tag">Sasaran</span>
                                                <span class="sc-num">4</span>
                                                <span class="sc-lbl">Mahir</span>
                                            </div>
                                            <div class="scale-card-btn" onclick="selectBatchIncScale('counting', 5, this)"><span class="sc-num">5</span><span class="sc-lbl">Cemerlang</span></div>
                                        </div>
                                        <div class="domain-target-banner ok" id="incBannerCounting">
                                            &#10003; Mencapai sasaran umur. Tiada makluman dihantar.
                                        </div>
                                    </div>

                                    <div>
                                        <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: block; margin-bottom: 6px;">KOMEN GURU: MENGIRA</label>
                                        <textarea name="incCountingComment" class="nb-textarea" rows="3" placeholder="Komen untuk semua murid yang ikut kelas (pilihan)"></textarea>
                                    </div>
                                </div>

                            </div>
                        </div>

                        <!-- KAD 2C: AKTIVITI DI RUMAH (PILIHAN) -->
                        <div class="nb-card" id="step2HomeCard">
                            <div style="display: flex; align-items: center; gap: 8px; margin-bottom: 8px;">
                                <h3 style="font-size: 1rem; font-weight: 900;">Aktiviti di rumah</h3>
                                <span class="nb-badge" style="background: #F1F5F9; color: #475569; border-color: #94A3B8;">PILIHAN</span>
                            </div>
                            <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: block; margin-bottom: 6px;">
                                CADANGAN UNTUK IBU BAPA
                            </label>
                            <textarea name="incHomeRecommendation" id="incHomeRecommendationInput" class="nb-textarea" rows="2" placeholder="Contoh: Luangkan 10 minit membaca buku bergambar bersama anak di rumah."></textarea>
                        </div>
                    </div>

                    <!-- ==================================================================
                         LANGKAH 3: MURID YANG DINILAI BERBEZA (SELARAS DENGAN LANGKAH 2)
                         ================================================================== -->
                    <div class="step-panel" id="batchPanel3">

                        <!-- KAD PENJELASAN & RUJUKAN NILAI KELAS -->
                        <div class="nb-card" id="diffStepHeaderCard">
                            <div style="display: flex; align-items: center; gap: 10px;">
                                <span class="nb-badge badge-yellow">LANGKAH 3</span>
                                <h2 style="font-size: 1.15rem; font-weight: 900;">Ubah hanya apa yang berbeza</h2>
                            </div>
                            <p style="font-size: 0.78rem; color: #64748B; font-weight: 600; margin-top: 4px;">
                                Setiap murid bermula dengan nilai kelas. Ubah skala dan komen domain yang berbeza sahaja, domain lain kekal ikut kelas.
                            </p>

                            <div class="diff-class-ref-row">
                                <span style="font-size: 0.68rem; font-weight: 900; color: #64748B; text-transform: uppercase; letter-spacing: 0.4px;">NILAI KELAS</span>
                                <div class="diff-ref-pill">
                                    <span class="nb-badge badge-yellow" style="padding: 2px 8px;">MEMBACA</span>
                                    <span id="refClassReadText">4 Mahir</span>
                                </div>
                                <div class="diff-ref-pill">
                                    <span class="nb-badge badge-coral" style="padding: 2px 8px;">MENULIS</span>
                                    <span id="refClassWriteText">4 Mahir</span>
                                </div>
                                <div class="diff-ref-pill">
                                    <span class="nb-badge badge-mint" style="padding: 2px 8px;">MENGIRA</span>
                                    <span id="refClassCountText">4 Mahir</span>
                                </div>
                            </div>
                        </div>

                        <!-- KAD JIKA TIADA MURID BERBEZA -->
                        <div class="nb-card" id="noDifferentCard" style="display: none;">
                            <div style="display: flex; align-items: center; gap: 12px;">
                                <div style="width: 40px; height: 40px; border-radius: 12px; background: #D1FAE5; border: 2px solid var(--border-dark); display: flex; align-items: center; justify-content: center; color: #065F46; font-weight: 900;">
                                    &#10003;
                                </div>
                                <div>
                                    <h3 style="font-size: 1rem; font-weight: 900;">Tiada Murid Berbeza</h3>
                                    <p style="font-size: 0.76rem; color: #475569; font-weight: 600;">
                                        Semua murid yang hadir mengikuti nilai kelas seragam pada <strong>Langkah 2</strong>. Klik Seterusnya untuk ke <strong>Langkah 4: Semak dan simpan</strong>.
                                    </p>
                                </div>
                            </div>
                        </div>

                        <!-- SENARAI KAD AKORDION BAGI SETIAP MURID BERBEZA -->
                        <div class="excluded-sections-stack" id="excludedSectionsContainer"></div>
                    </div>

                    <!-- ==================================================================
                         LANGKAH 4: SEMAK DAN SIMPAN (SEMUA MURID DALAM SATU JADUAL)
                         ================================================================== -->
                    <div class="step-panel" id="batchPanel4">

                        <!-- KAD 4A: SEMUA MURID DALAM SATU JADUAL -->
                        <div class="nb-card">
                            <div style="display: flex; justify-content: space-between; align-items: flex-start; flex-wrap: wrap; gap: 10px;">
                                <div>
                                    <div style="display: flex; align-items: center; gap: 10px;">
                                        <span class="nb-badge badge-yellow">LANGKAH 4</span>
                                        <h2 style="font-size: 1.15rem; font-weight: 900;">Semua murid dalam satu jadual</h2>
                                    </div>
                                    <p style="font-size: 0.78rem; color: #64748B; font-weight: 600; margin-top: 4px;">
                                        Sel berwarna ungu berbeza daripada nilai kelas. Semak komen setiap domain dan cadangan ibu bapa sebelum menyimpan.
                                    </p>
                                </div>

                                <div style="display: flex; gap: 6px; flex-wrap: wrap;">
                                    <span class="nb-badge" style="background: #FFFFFF; color: var(--border-dark);" id="revBadgeTotal">0 MURID</span>
                                    <span class="nb-badge badge-success" id="revBadgeSame">0 IKUT KELAS</span>
                                    <span class="nb-badge badge-purple" id="revBadgeDiff">0 BERBEZA</span>
                                    <span class="nb-badge badge-amber" id="revBadgeAlerts">0 MAKLUMAN</span>
                                </div>
                            </div>

                            <div class="review-table-wrap">
                                <div class="review-table-head">
                                    <div>MURID</div>
                                    <div><span class="nb-badge badge-yellow" style="padding: 3px 10px;">MEMBACA</span></div>
                                    <div><span class="nb-badge badge-coral" style="padding: 3px 10px;">MENULIS</span></div>
                                    <div><span class="nb-badge badge-mint" style="padding: 3px 10px;">MENGIRA</span></div>
                                    <div>CADANGAN IBU BAPA DI RUMAH</div>
                                </div>

                                <div class="review-table-rows" id="reviewOneTableRows"></div>
                            </div>
                        </div>

                        <!-- KAD 4B: PRATONTON MAKLUMAN KE PORTAL IBU BAPA -->
                        <div class="nb-card" id="parentAlertPreviewCard">
                            <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px;">
                                <h3 style="font-size: 1.05rem; font-weight: 900; color: var(--border-dark);">
                                    Pratonton makluman ke portal ibu bapa
                                </h3>
                                <span class="nb-badge badge-amber" id="alertCardCountBadge">0 MAKLUMAN</span>
                            </div>

                            <div id="parentAlertEmptyBox" style="display: none; margin-top: 12px; padding: 12px 16px; border: 1.8px solid #10B981; border-radius: 14px; background: #ECFDF5; font-size: 0.78rem; font-weight: 700; color: #065F46;">
                                &#10003; Semua murid mencapai sasaran umur (Skala 4: Mahir). Tiada makluman di bawah sasaran akan dihantar kepada ibu bapa.
                            </div>

                            <div class="parent-alert-preview-list" id="parentAlertPreviewList"></div>
                        </div>
                    </div>

                    <!-- BAR NAVIGASI & SIMPAN BAWAH (SELURUH KELAS) -->
                    <div class="nb-card" style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px;">
                        <div style="font-size: 0.78rem; font-weight: 700; color: #475569; display: flex; align-items: flex-start; gap: 8px;">
                            <span id="batchBottomIcon" style="color: var(--purple-accent); display: inline-flex; align-items: center; margin-top: 2px;">
                                <%= IconUtil.icon("Info", "icon-sm") %>
                            </span>
                            <div id="batchBottomStatusText">Kelas <%= initialClass %>: 0 ikut kelas, 0 dinilai berbeza.</div>
                        </div>

                        <div style="display: flex; gap: 10px; align-items: center; flex-wrap: wrap;">
                            <button type="button" class="nb-btn" id="btnBatchPrev" onclick="prevBatchStep()" style="display: none;">
                                <%= IconUtil.icon("ArrowLeft", "icon-xs") %>
                                <span>Kembali</span>
                            </button>

                            <a href="${pageContext.request.contextPath}/ProgressServlet?studentId=${initialStudentId}" class="nb-btn" id="btnBatchCancel">
                                Batal
                            </a>

                            <button type="button" class="nb-btn nb-btn-yellow" id="btnBatchNext" onclick="nextBatchStep()" style="padding: 10px 22px;">
                                <span id="btnBatchNextLabel">Seterusnya: Nilai kelas</span>
                                <%= IconUtil.icon("ArrowRight", "icon-xs") %>
                            </button>

                            <button type="submit" class="nb-btn nb-btn-yellow" id="btnBatchSubmit" style="display: none; padding: 10px 22px;">
                                <span>&#10003;</span>
                                <span id="btnBatchSubmitLabel">Simpan 0 rekod</span>
                            </button>
                        </div>
                    </div>
                </form>
                <% } %>

                <!-- ======================================================================
                     MOD B: SEORANG MURID (INDIVIDUAL PUPIL)
                     ====================================================================== -->
                <form action="${pageContext.request.contextPath}/createProgress" method="POST" id="progressForm" style="<%= isEditMode ? "" : "display:none;" %>">
                    <input type="hidden" name="submissionMode" value="individual">
                    <input type="hidden" name="studentID" id="formStudentID" value="${initialStudentId}">
                    <input type="hidden" name="editProgressID" value="<%= editProgressIdVal %>">
                    <input type="hidden" name="editReportDate" value="<%= isEditMode ? editReportDate.trim() : "" %>">

                    <div class="nb-card">
                        <div style="display: grid; grid-template-columns: 2fr 1fr 1fr; gap: 16px; align-items: start;">
                            <div style="background: #FFF; border: 2px solid var(--border-dark); border-radius: 18px; padding: 14px 16px; box-shadow: var(--shadow-sm); display: flex; gap: 14px; align-items: flex-start;">
                                <div style="width: 44px; height: 44px; background: var(--yellow-accent); border: 2px solid var(--border-dark); border-radius: 14px; display: flex; align-items: center; justify-content: center; color: var(--border-dark); flex-shrink: 0; box-shadow: var(--shadow-sm); margin-top: 4px;">
                                    <%= IconUtil.icon("Smile", "icon-md") %>
                                </div>

                                <div style="flex-grow: 1; display: flex; flex-direction: column; gap: 10px;">
                                    <div>
                                        <label style="font-size: 0.65rem; font-weight: 900; text-transform: uppercase; color: #64748B; display: block; margin-bottom: 4px;">
                                            PILIHAN KELAS
                                        </label>
                                        <select id="classSelect" class="nb-select" onchange="filterStudentsByClass()">
                                            <option value="ALL">Semua Kelas (${oracleStudents.size()} Murid)</option>
                                            <c:forEach var="cls" items="${oracleClasses}">
                                                <option value="${cls}" ${cls == initialClass ? 'selected' : ''}>${cls}</option>
                                            </c:forEach>
                                        </select>
                                    </div>

                                    <div>
                                        <label style="font-size: 0.65rem; font-weight: 900; text-transform: uppercase; color: #64748B; display: block; margin-bottom: 4px;">
                                            MURID SASARAN
                                        </label>
                                        <select id="studentSelect" class="nb-select" onchange="updateStudentContext(this)">
                                            <c:forEach var="st" items="${oracleStudents}">
                                                <c:set var="stClass" value="${studentClassMap[st.studentID]}" />
                                                <option value="${st.studentID}"
                                                        data-class="${stClass}"
                                                        data-age="${st.studentAge}"
                                                        data-parent="${parentNameMap[st.studentID]}"
                                                        ${st.studentID == initialStudentId ? 'selected' : ''}>
                                                    ${st.studentName} — ${stClass} (${st.studentAge} Tahun)
                                                </option>
                                            </c:forEach>
                                        </select>
                                    </div>

                                    <div style="display: flex; gap: 8px; align-items: center; flex-wrap: wrap;">
                                        <span class="nb-badge badge-target">
                                            <%= IconUtil.icon("Target", "icon-xs") %>
                                            <span id="lblTargetAge">SASARAN UMUR ${initialAge} TAHUN: SKALA 4: MAHIR</span>
                                        </span>
                                        <span style="font-size: 0.72rem; font-weight: 600; color: #475569;">
                                            Ibu Bapa: <strong id="lblParent" style="color: var(--border-dark);">${initialParent}</strong>
                                        </span>
                                    </div>
                                </div>
                            </div>

                            <div style="background: #FFF; border: 2px solid var(--border-dark); border-radius: 18px; padding: 14px 16px; box-shadow: var(--shadow-sm);">
                                <label style="font-size: 0.65rem; font-weight: 900; text-transform: uppercase; color: #64748B; display: flex; align-items: center; gap: 5px; margin-bottom: 6px;">
                                    <%= IconUtil.icon("Calendar", "icon-xs") %>
                                    <span>TARIKH PENILAIAN</span>
                                </label>
                                <input type="date" name="progressDate" id="progressDateInput" class="nb-input"
                                       value="<%= formDateVal %>" onchange="checkWeeklyDuplicate()" required>

                                <div id="weeklyWarningBox" style="display: none; margin-top: 10px; background: #FEF2F2; border: 2px solid #EF4444; border-radius: 12px; padding: 10px 12px; font-size: 0.72rem; color: #991B1B; line-height: 1.45;">
                                    <div style="font-weight: 900; display: flex; align-items: center; gap: 5px; margin-bottom: 3px;">
                                        <%= IconUtil.icon("AlertTriangle", "icon-xs") %>
                                        <span>REKOD MINGGU INI SUDAH WUJUD</span>
                                    </div>
                                    <div id="weeklyWarningText"></div>
                                </div>
                            </div>

                            <div style="background: #FFF; border: 2px solid var(--border-dark); border-radius: 18px; padding: 14px 16px; box-shadow: var(--shadow-sm);">
                                <label style="font-size: 0.65rem; font-weight: 900; text-transform: uppercase; color: #64748B; display: flex; align-items: center; gap: 5px; margin-bottom: 6px;">
                                    <%= IconUtil.icon("UserCheck", "icon-xs") %>
                                    <span>PENILAI</span>
                                </label>
                                <input type="text" class="nb-input" value="<%= formAssessorVal %>" readonly style="background: #F8FAFC; cursor: not-allowed;">
                            </div>
                        </div>
                    </div>

                    <!-- LIVE PREVIEW CARD CONTAINER -->
                    <div class="nb-card">
                        <div style="display: flex; justify-content: space-between; align-items: center; border-bottom: 1px solid rgba(45, 52, 54, 0.1); padding-bottom: 10px; flex-wrap: wrap; gap: 8px;">
                            <div style="display: flex; align-items: center; gap: 10px;">
                                <div style="width: 32px; height: 32px; border-radius: 10px; background: #FFE4E6; border: 2px solid var(--border-dark); display: flex; align-items: center; justify-content: center; color: #E11D48;">
                                    <%= IconUtil.icon("Eye", "icon-xs") %>
                                </div>
                                <div>
                                    <h3 style="font-size: 0.95rem; font-weight: 900; display: flex; align-items: center; gap: 6px;">
                                        Pratonton Kad Rekod 3 Teras &amp; Carta Radar
                                        <span style="width: 8px; height: 8px; background: #10B981; border-radius: 50%; display: inline-block;"></span>
                                    </h3>
                                    <p style="font-size: 0.7rem; color: #64748B; font-weight: 600;">
                                        Peringatan: Umur <strong id="lblPreviewAge">${initialAge} tahun</strong> disasarkan mencapai <strong>Skala 4: Mahir</strong>.
                                    </p>
                                </div>
                            </div>
                            <span class="nb-badge" style="background: #FFF; border: 2px solid var(--border-dark);">SEGERAK RADAR &amp; AMARAN</span>
                        </div>

                        <div class="preview-grid">
                            <div class="preview-card" id="prevCard1" onclick="goToStep(1)">
                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;">
                                        <span class="nb-badge badge-yellow"><%= IconUtil.icon("BookOpen", "icon-xs") %><span>MEMBACA</span></span>
                                        <span class="nb-badge <%= readScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="prevReadingBadge">
                                            <%= readScaleVal >= 4 ? "CAPAI SASARAN" : "PERLU BIMBINGAN" %>
                                        </span>
                                    </div>
                                    <h4 style="font-size: 0.85rem; font-weight: 900; margin-bottom: 4px;" id="prevReadingTitle"><%= readTopicVal %></h4>
                                    <p style="font-size: 0.7rem; color: #475569; font-weight: 600;">Status: <strong id="prevReadingStatusTxt"><%= statusNames[readScaleVal] %></strong></p>
                                </div>
                                <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px dashed #CBD5E1; padding-top: 8px; margin-top: 12px; font-size: 0.75rem;">
                                    <span style="color: #64748B; font-weight: 700;">Paksi Radar: <strong style="color: var(--border-dark);" id="prevReadingRadar"><%= readScaleVal * 2 %>/10</strong></span>
                                    <span style="font-weight: 900;" id="prevReadingScale">Skala <%= readScaleVal %>/5</span>
                                </div>
                            </div>

                            <div class="preview-card locked" id="prevCard2" onclick="goToStep(2)">
                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;">
                                        <span class="nb-badge badge-coral"><%= IconUtil.icon("PenTool", "icon-xs") %><span>MENULIS</span></span>
                                        <span class="nb-badge <%= writeScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="prevWritingBadge">
                                            <%= writeScaleVal >= 4 ? "CAPAI SASARAN" : "PERLU BIMBINGAN" %>
                                        </span>
                                    </div>
                                    <h4 style="font-size: 0.85rem; font-weight: 900; margin-bottom: 4px;" id="prevWritingTitle"><%= writeTopicVal %></h4>
                                    <p style="font-size: 0.7rem; color: #475569; font-weight: 600;">Status: <strong id="prevWritingStatusTxt"><%= statusNames[writeScaleVal] %></strong></p>
                                </div>
                                <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px dashed #CBD5E1; padding-top: 8px; margin-top: 12px; font-size: 0.75rem;">
                                    <span style="color: #64748B; font-weight: 700;">Paksi Radar: <strong style="color: var(--border-dark);" id="prevWritingRadar"><%= writeScaleVal * 2 %>/10</strong></span>
                                    <span style="font-weight: 900;" id="prevWritingScale">Skala <%= writeScaleVal %>/5</span>
                                </div>
                            </div>

                            <div class="preview-card locked" id="prevCard3" onclick="goToStep(3)">
                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;">
                                        <span class="nb-badge badge-mint"><%= IconUtil.icon("Hash", "icon-xs") %><span>MENGIRA</span></span>
                                        <span class="nb-badge <%= countScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="prevCountingBadge">
                                            <%= countScaleVal >= 4 ? "CAPAI SASARAN" : "PERLU BIMBINGAN" %>
                                        </span>
                                    </div>
                                    <h4 style="font-size: 0.85rem; font-weight: 900; margin-bottom: 4px;" id="prevCountingTitle"><%= countTopicVal %></h4>
                                    <p style="font-size: 0.7rem; color: #475569; font-weight: 600;">Status: <strong id="prevCountingStatusTxt"><%= statusNames[countScaleVal] %></strong></p>
                                </div>
                                <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px dashed #CBD5E1; padding-top: 8px; margin-top: 12px; font-size: 0.75rem;">
                                    <span style="color: #64748B; font-weight: 700;">Paksi Radar: <strong style="color: var(--border-dark);" id="prevCountingRadar"><%= countScaleVal * 2 %>/10</strong></span>
                                    <span style="font-weight: 900;" id="prevCountingScale">Skala <%= countScaleVal %>/5</span>
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- 4-STEP WIZARD BAR (INDIVIDUAL) -->
                    <div class="step-wizard-grid" id="stepWizardBar">
                        <button type="button" class="step-pill-btn active" id="stepTab1" onclick="goToStep(1)">
                            <span class="step-num-circle" id="stepCircle1">1</span>
                            <div><div class="step-pill-title">Membaca</div><div class="step-pill-sub">Langkah 1: Kemahiran Membaca</div></div>
                        </button>
                        <button type="button" class="step-pill-btn locked" id="stepTab2" onclick="goToStep(2)">
                            <span class="step-num-circle" id="stepCircle2">2</span>
                            <div><div class="step-pill-title">Menulis</div><div class="step-pill-sub">Langkah 2: Kemahiran Menulis</div></div>
                        </button>
                        <button type="button" class="step-pill-btn locked" id="stepTab3" onclick="goToStep(3)">
                            <span class="step-num-circle" id="stepCircle3">3</span>
                            <div><div class="step-pill-title">Mengira</div><div class="step-pill-sub">Langkah 3: Kemahiran Mengira</div></div>
                        </button>
                        <button type="button" class="step-pill-btn locked" id="stepTab4" onclick="goToStep(4)">
                            <span class="step-num-circle" id="stepCircle4">4</span>
                            <div><div class="step-pill-title">Cadangan</div><div class="step-pill-sub">Langkah 4: Aktiviti di Rumah</div></div>
                        </button>
                    </div>

                    <!-- LANGKAH 1: MEMBACA -->
                    <div class="nb-card step-panel active" id="stepPanel1">
                        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 14px;">
                            <div style="width: 38px; height: 38px; background: var(--yellow-accent); border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center;">
                                <%= IconUtil.icon("BookOpen", "icon-sm") %>
                            </div>
                            <div>
                                <div style="display: flex; gap: 6px; align-items: center;">
                                    <span class="nb-badge badge-yellow">TERAS 1</span>
                                    <h2 style="font-size: 1.05rem; font-weight: 900;">Membaca (Fonik &amp; Kemahiran Membaca)</h2>
                                </div>
                                <p style="font-size: 0.7rem; color: #64748B;">Pentaksiran penguasaan vokal, konsonan, suku kata terbuka (KV) &amp; pemahaman teks bacaan.</p>
                            </div>
                        </div>

                        <label style="font-size: 0.75rem; font-weight: 900; display: block; margin-bottom: 4px;">Tajuk / Topik Pentaksiran Membaca <span style="color:red;">*</span></label>
                        <input type="text" name="readingTopic" id="readingTopic" class="nb-input" value="<%= readTopicVal %>" oninput="updateLivePreview()" required>

                        <div class="scale-selector-container">
                            <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
                                <div>
                                    <label style="font-size: 0.75rem; font-weight: 900; display: flex; align-items: center; gap: 5px;">
                                        <%= IconUtil.icon("Award", "icon-xs") %>
                                        <span>Skala Penilaian Perkembangan (Skala 1 - 5)</span>
                                    </label>
                                    <p style="font-size: 0.68rem; color: #64748B;">Paksi Radar: <span id="lblReadingAxis"><%= readScaleVal * 2 %>.0</span>/10.</p>
                                </div>
                                <div style="display: flex; gap: 6px;">
                                    <span class="nb-badge" style="background:#FFF;">Skala <span id="lblReadingScale"><%= readScaleVal %></span> / 5</span>
                                    <span class="nb-badge badge-yellow" id="lblReadingStatus"><%= statusNames[readScaleVal] %></span>
                                </div>
                            </div>

                            <input type="hidden" name="readingRating" id="reading_scale" value="<%= readScaleVal %>">
                            <div class="scale-grid">
                                <div class="scale-btn <%= readScaleVal == 1 ? "active-yellow" : "" %>" onclick="selectScale('reading', 1, 'yellow', this)"><span class="num">1</span><span class="lbl">Bermula</span></div>
                                <div class="scale-btn <%= readScaleVal == 2 ? "active-yellow" : "" %>" onclick="selectScale('reading', 2, 'yellow', this)"><span class="num">2</span><span class="lbl">Asas</span></div>
                                <div class="scale-btn <%= readScaleVal == 3 ? "active-yellow" : "" %>" onclick="selectScale('reading', 3, 'yellow', this)"><span class="num">3</span><span class="lbl">Membangun</span></div>
                                <div class="scale-btn <%= readScaleVal == 4 ? "active-yellow" : "" %>" onclick="selectScale('reading', 4, 'yellow', this)">
                                    <span class="target-pill">SASARAN</span><span class="num">4</span><span class="lbl">Mahir</span>
                                </div>
                                <div class="scale-btn <%= readScaleVal == 5 ? "active-yellow" : "" %>" onclick="selectScale('reading', 5, 'yellow', this)"><span class="num">5</span><span class="lbl">Cemerlang</span></div>
                            </div>

                            <div class="benchmark-box <%= readScaleVal >= 4 ? "ok" : "alert" %>" id="readingBenchmarkBox">
                                <span id="readingBenchmarkText"><%= readScaleVal >= 4 ? "Mencapai Penanda Aras Umur (Skala 4: Mahir)" : "AMARAN JURANG PERKEMBANGAN" %></span>
                                <span class="nb-badge <%= readScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="readingBenchmarkBadge"><%= readScaleVal >= 4 ? "Sasaran Tercapai" : "Jurang -" + (4 - readScaleVal) + " Skala" %></span>
                            </div>
                        </div>

                        <div style="margin-top: 16px;">
                            <label style="font-size: 0.78rem; font-weight: 900; display: flex; align-items: center; gap: 6px; margin-bottom: 6px;">
                                <%= IconUtil.icon("MessageSquare", "icon-xs") %>
                                <span>Komen &amp; Pemerhatian Guru (Membaca)</span>
                            </label>
                            <textarea name="readingComment" class="nb-textarea" rows="4" placeholder="Tulis komen atau pemerhatian guru..."><%= readNotesVal %></textarea>
                        </div>
                    </div>

                    <!-- LANGKAH 2: MENULIS -->
                    <div class="nb-card step-panel" id="stepPanel2">
                        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 14px;">
                            <div style="width: 38px; height: 38px; background: var(--coral-accent); color:#FFF; border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center;">
                                <%= IconUtil.icon("PenTool", "icon-sm") %>
                            </div>
                            <div>
                                <div style="display: flex; gap: 6px; align-items: center;">
                                    <span class="nb-badge badge-coral">TERAS 2</span>
                                    <h2 style="font-size: 1.05rem; font-weight: 900;">Menulis (Motor Halus &amp; Kemahiran Menulis)</h2>
                                </div>
                                <p style="font-size: 0.7rem; color: #64748B;">Pentaksiran genggaman pensel tripod, kawalan koordinasi tangan-mata, dan pembentukan huruf.</p>
                            </div>
                        </div>

                        <label style="font-size: 0.75rem; font-weight: 900; display: block; margin-bottom: 4px;">Tajuk / Topik Pentaksiran Menulis <span style="color:red;">*</span></label>
                        <input type="text" name="writingTopic" id="writingTopic" class="nb-input" value="<%= writeTopicVal %>" oninput="updateLivePreview()" required>

                        <div class="scale-selector-container">
                            <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
                                <div>
                                    <label style="font-size: 0.75rem; font-weight: 900; display: flex; align-items: center; gap: 5px;">
                                        <%= IconUtil.icon("Award", "icon-xs") %>
                                        <span>Skala Penilaian Perkembangan (Skala 1 - 5)</span>
                                    </label>
                                    <p style="font-size: 0.68rem; color: #64748B;">Paksi Radar: <span id="lblWritingAxis"><%= writeScaleVal * 2 %>.0</span>/10.</p>
                                </div>
                                <div style="display: flex; gap: 6px;">
                                    <span class="nb-badge" style="background:#FFF;">Skala <span id="lblWritingScale"><%= writeScaleVal %></span> / 5</span>
                                    <span class="nb-badge badge-coral" id="lblWritingStatus"><%= statusNames[writeScaleVal] %></span>
                                </div>
                            </div>

                            <input type="hidden" name="writingRating" id="writing_scale" value="<%= writeScaleVal %>">
                            <div class="scale-grid">
                                <div class="scale-btn <%= writeScaleVal == 1 ? "active-coral" : "" %>" onclick="selectScale('writing', 1, 'coral', this)"><span class="num">1</span><span class="lbl">Bermula</span></div>
                                <div class="scale-btn <%= writeScaleVal == 2 ? "active-coral" : "" %>" onclick="selectScale('writing', 2, 'coral', this)"><span class="num">2</span><span class="lbl">Asas</span></div>
                                <div class="scale-btn <%= writeScaleVal == 3 ? "active-coral" : "" %>" onclick="selectScale('writing', 3, 'coral', this)"><span class="num">3</span><span class="lbl">Membangun</span></div>
                                <div class="scale-btn <%= writeScaleVal == 4 ? "active-coral" : "" %>" onclick="selectScale('writing', 4, 'coral', this)">
                                    <span class="target-pill">SASARAN</span><span class="num">4</span><span class="lbl">Mahir</span>
                                </div>
                                <div class="scale-btn <%= writeScaleVal == 5 ? "active-coral" : "" %>" onclick="selectScale('writing', 5, 'coral', this)"><span class="num">5</span><span class="lbl">Cemerlang</span></div>
                            </div>

                            <div class="benchmark-box <%= writeScaleVal >= 4 ? "ok" : "alert" %>" id="writingBenchmarkBox">
                                <span id="writingBenchmarkText"><%= writeScaleVal >= 4 ? "Mencapai Penanda Aras Umur (Skala 4: Mahir)" : "AMARAN JURANG PERKEMBANGAN" %></span>
                                <span class="nb-badge <%= writeScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="writingBenchmarkBadge"><%= writeScaleVal >= 4 ? "Sasaran Tercapai" : "Jurang -" + (4 - writeScaleVal) + " Skala" %></span>
                            </div>
                        </div>

                        <div style="margin-top: 16px;">
                            <label style="font-size: 0.78rem; font-weight: 900; display: flex; align-items: center; gap: 6px; margin-bottom: 6px;">
                                <%= IconUtil.icon("MessageSquare", "icon-xs") %>
                                <span>Komen &amp; Pemerhatian Guru (Menulis)</span>
                            </label>
                            <textarea name="writingComment" class="nb-textarea" rows="4" placeholder="Tulis komen atau pemerhatian guru..."><%= writeNotesVal %></textarea>
                        </div>
                    </div>

                    <!-- LANGKAH 3: MENGIRA -->
                    <div class="nb-card step-panel" id="stepPanel3">
                        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 14px;">
                            <div style="width: 38px; height: 38px; background: var(--mint-accent); border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center;">
                                <%= IconUtil.icon("Hash", "icon-sm") %>
                            </div>
                            <div>
                                <div style="display: flex; gap: 6px; align-items: center;">
                                    <span class="nb-badge badge-mint">TERAS 3</span>
                                    <h2 style="font-size: 1.05rem; font-weight: 900;">Mengira (Nombor, Operasi &amp; Bentuk Geometri)</h2>
                                </div>
                                <p style="font-size: 0.7rem; color: #64748B;">Pentaksiran pembilangan objek 1-ke-1, pengecaman angka, bentuk 2D dan operasi matematik awal.</p>
                            </div>
                        </div>

                        <label style="font-size: 0.75rem; font-weight: 900; display: block; margin-bottom: 4px;">Tajuk / Topik Pentaksiran Mengira <span style="color:red;">*</span></label>
                        <input type="text" name="countingTopic" id="countingTopic" class="nb-input" value="<%= countTopicVal %>" oninput="updateLivePreview()" required>

                        <div class="scale-selector-container">
                            <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
                                <div>
                                    <label style="font-size: 0.75rem; font-weight: 900; display: flex; align-items: center; gap: 5px;">
                                        <%= IconUtil.icon("Award", "icon-xs") %>
                                        <span>Skala Penilaian Perkembangan (Skala 1 - 5)</span>
                                    </label>
                                    <p style="font-size: 0.68rem; color: #64748B;">Paksi Radar: <span id="lblCountingAxis"><%= countScaleVal * 2 %>.0</span>/10.</p>
                                </div>
                                <div style="display: flex; gap: 6px;">
                                    <span class="nb-badge" style="background:#FFF;">Skala <span id="lblCountingScale"><%= countScaleVal %></span> / 5</span>
                                    <span class="nb-badge badge-mint" id="lblCountingStatus"><%= statusNames[countScaleVal] %></span>
                                </div>
                            </div>

                            <input type="hidden" name="countingRating" id="counting_scale" value="<%= countScaleVal %>">
                            <div class="scale-grid">
                                <div class="scale-btn <%= countScaleVal == 1 ? "active-mint" : "" %>" onclick="selectScale('counting', 1, 'mint', this)"><span class="num">1</span><span class="lbl">Bermula</span></div>
                                <div class="scale-btn <%= countScaleVal == 2 ? "active-mint" : "" %>" onclick="selectScale('counting', 2, 'mint', this)"><span class="num">2</span><span class="lbl">Asas</span></div>
                                <div class="scale-btn <%= countScaleVal == 3 ? "active-mint" : "" %>" onclick="selectScale('counting', 3, 'mint', this)"><span class="num">3</span><span class="lbl">Membangun</span></div>
                                <div class="scale-btn <%= countScaleVal == 4 ? "active-mint" : "" %>" onclick="selectScale('counting', 4, 'mint', this)">
                                    <span class="target-pill">SASARAN</span><span class="num">4</span><span class="lbl">Mahir</span>
                                </div>
                                <div class="scale-btn <%= countScaleVal == 5 ? "active-mint" : "" %>" onclick="selectScale('counting', 5, 'mint', this)"><span class="num">5</span><span class="lbl">Cemerlang</span></div>
                            </div>

                            <div class="benchmark-box <%= countScaleVal >= 4 ? "ok" : "alert" %>" id="countingBenchmarkBox">
                                <span id="countingBenchmarkText"><%= countScaleVal >= 4 ? "Mencapai Penanda Aras Umur (Skala 4: Mahir)" : "AMARAN JURANG PERKEMBANGAN" %></span>
                                <span class="nb-badge <%= countScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="countingBenchmarkBadge"><%= countScaleVal >= 4 ? "Sasaran Tercapai" : "Jurang -" + (4 - countScaleVal) + " Skala" %></span>
                            </div>
                        </div>

                        <div style="margin-top: 16px;">
                            <label style="font-size: 0.78rem; font-weight: 900; display: flex; align-items: center; gap: 6px; margin-bottom: 6px;">
                                <%= IconUtil.icon("MessageSquare", "icon-xs") %>
                                <span>Komen &amp; Pemerhatian Guru (Mengira)</span>
                            </label>
                            <textarea name="countingComment" class="nb-textarea" rows="4" placeholder="Tulis komen atau pemerhatian guru..."><%= countNotesVal %></textarea>
                        </div>
                    </div>

                    <!-- LANGKAH 4: CADANGAN AKTIVITI DI RUMAH -->
                    <div class="nb-card step-panel" id="stepPanel4">
                        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 12px;">
                            <div style="width: 36px; height: 36px; border-radius: 12px; background: #EEF2FF; border: 2px solid var(--border-dark); display: flex; align-items: center; justify-content: center; color: #4338CA;">
                                <%= IconUtil.icon("Home", "icon-sm") %>
                            </div>
                            <div>
                                <div style="display: flex; align-items: center; gap: 6px; margin-bottom: 2px;">
                                    <span class="nb-badge badge-purple">LANGKAH 4</span>
                                    <h3 style="font-size: 1rem; font-weight: 900;">Cadangan Perkongsian Aktiviti di Rumah (Untuk Ibu Bapa)</h3>
                                </div>
                                <p style="font-size: 0.72rem; color: #64748B;">Saranan praktikal untuk ibu bapa terus menyokong perkembangan murid di rumah secara santai.</p>
                            </div>
                        </div>
                        <textarea name="homeRecommendation" class="nb-textarea" rows="4" placeholder="Contoh: Ibu bapa digalakkan meluangkan masa 10 minit membaca buku cerita bergambar bersama anak..."><%= isEditMode ? savedHomeRec : "" %></textarea>
                    </div>

                    <!-- BAR BAWAH (SEORANG MURID) -->
                    <div class="nb-card" style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px;">
                        <div style="font-size: 0.75rem; font-weight: 700; color: #475569; display: flex; align-items: center; gap: 8px; max-width: 560px;">
                            <span id="bottomStatusIcon" style="color: var(--purple-accent); display: inline-flex; align-items: center;">
                                <%= IconUtil.icon("Info", "icon-sm") %>
                            </span>
                            <span id="bottomStatusText">Semua skor mencapai penanda aras umur (Skala 4: Mahir).</span>
                        </div>

                        <div style="display: flex; gap: 10px; align-items: center; flex-wrap: wrap;">
                            <button type="button" class="nb-btn" id="btnPrevStep" onclick="prevStep()" style="display: none;">
                                <%= IconUtil.icon("ArrowLeft", "icon-xs") %>
                                <span>Sebelumnya</span>
                            </button>

                            <a href="${pageContext.request.contextPath}/ProgressServlet?studentId=${initialStudentId}" class="nb-btn" id="btnCancelForm">
                                Batal
                            </a>

                            <button type="button" class="nb-btn nb-btn-yellow" id="btnNextStep" onclick="nextStep()" style="padding: 9px 22px;">
                                <span id="btnNextLabel">Seterusnya: Menulis</span>
                                <%= IconUtil.icon("ArrowRight", "icon-xs") %>
                            </button>

                            <button type="submit" class="nb-btn nb-btn-yellow" id="btnFinalSubmit" style="display: none; padding: 10px 24px;">
                                <%= IconUtil.icon("Save", "icon-xs") %>
                                <span><%= isEditMode ? "Kemas Kini Rekod Pentaksiran" : "Simpan Semua Rekod Pentaksiran (3 Teras)" %></span>
                            </button>
                        </div>
                    </div>
                </form>

            </div>
        </div>
    </main>
</div>

<script>
    const statusTextMap = { 1: "BERMULA", 2: "ASAS", 3: "MEMBANGUN", 4: "MAHIR", 5: "CEMERLANG" };
    const statusTitleMap = { 1: "Bermula", 2: "Asas", 3: "Membangun", 4: "Mahir", 5: "Cemerlang" };
    const domainMalayMap = { Reading: "Membaca", Writing: "Menulis", Counting: "Mengira" };
    const stepNextNames = { 1: "Seterusnya: Menulis", 2: "Seterusnya: Mengira", 3: "Seterusnya: Cadangan" };
    const assessorFullName = "<%= escJs(formAssessorVal) %>";

    const allStudentsData = [
        <%
            for (int i = 0; i < oracleStudents.size(); i++) {
                Student st = oracleStudents.get(i);
                int sid = st.getStudentID();
                String sName = escJs(st.getStudentName());
                String sCls = escJs(studentClassMap.getOrDefault(sid, "Kindergarten 5B"));
                String pName = escJs(parentNameMap.getOrDefault(sid, "-"));
                if (i > 0) out.print(",");
        %>
        { id: "<%= sid %>", name: "<%= sName %>", studentClass: "<%= sCls %>", age: <%= st.getStudentAge() %>, parent: "<%= pName %>" }
        <% } %>
    ];

    const allStudentOptions = [];
    let currentStep = 1;
    let maxUnlockedStep = <%= isEditMode ? 4 : 1 %>;

    const existingDatesByStudent = {
        <%
           int sCount = 0;
           for (Map.Entry<Integer, List<String>> entry : studentExistingDates.entrySet()) {
               if (sCount++ > 0) out.print(",");
        %>
        "<%= entry.getKey() %>": [<%
            List<String> dList = entry.getValue();
            for (int j = 0; j < dList.size(); j++) {
                if (j > 0) out.print(",");
                out.print("\"" + dList.get(j) + "\"");
            }
        %>]<% } %>
    };

    const isCurrentlyEditMode = <%= isEditMode %>;
    const originalEditDate = "<%= isEditMode ? escJs(editReportDate.trim()) : "" %>";

    // State bagi Seluruh Kelas
    let batchCurrentStep = 1;
    let batchClassPupils = [];
    let batchPupilStatusMap = {}; // { studentId: 'same' | 'different' | 'absent' }
    let batchDifferentPupils = []; // [{ studentId, expanded, reason, reading, writing, counting, readingComment, writingComment, countingComment, homeRec }]

    document.addEventListener("DOMContentLoaded", function () {
        const studentSelect = document.getElementById("studentSelect");
        if (studentSelect) {
            Array.from(studentSelect.options).forEach(opt => {
                allStudentOptions.push({
                    value: opt.value,
                    text: opt.text,
                    studentClass: opt.getAttribute("data-class") || "",
                    age: opt.getAttribute("data-age") || "5",
                    parent: opt.getAttribute("data-parent") || "-",
                    selected: opt.selected
                });
            });
            filterStudentsByClass(true);
        }
        updateLivePreview();
        checkWeeklyDuplicate();
        goToStep(1);

        if (!isCurrentlyEditMode) {
            updateBatchClassDropdownCounts();
            updateBatchWeekDisplay();
            loadBatchClassPupils();
            handleTopicInputChange("Reading");
            handleTopicInputChange("Writing");
            handleTopicInputChange("Counting");
            goToBatchStep(1);
        }
    });

    /* ========================================================================
       PENUKAR MOD (SELURUH KELAS vs SEORANG MURID)
       ======================================================================== */
    function switchFormMode(mode) {
        const batchForm = document.getElementById("batchProgressForm");
        const indForm = document.getElementById("progressForm");
        const btnBatch = document.getElementById("btnModeBatch");
        const btnInd = document.getElementById("btnModeIndividual");
        const subEl = document.getElementById("entryModeSubtitle");

        if (mode === "batch") {
            if (batchForm) batchForm.style.display = "flex";
            if (indForm) indForm.style.display = "none";
            if (btnBatch) btnBatch.classList.add("active");
            if (btnInd) btnInd.classList.remove("active");
            if (subEl) subEl.innerHTML = "1) Kelas &amp; tajuk &rarr; 2) Nilai kelas (Sama / Berbeza / Tiada) &rarr; 3) Murid berbeza &rarr; 4) Semak dan simpan.";
            updateTopHeaderForBatchStep(batchCurrentStep);
        } else {
            if (batchForm) batchForm.style.display = "none";
            if (indForm) indForm.style.display = "flex";
            if (btnBatch) btnBatch.classList.remove("active");
            if (btnInd) btnInd.classList.add("active");
            if (subEl) subEl.innerText = "Nilai seorang murid yang dipilih secara individu.";
            const mainTitle = document.getElementById("topHeaderMainTitle");
            if (mainTitle) mainTitle.innerText = "Borang Pentaksiran Bersepadu (Membaca, Menulis & Mengira)";
        }
    }

    function updateTopHeaderForBatchStep(stepNum) {
        if (isCurrentlyEditMode) return;
        const clsName = document.getElementById("batchClassSelect")?.value || "";
        const subPill = document.getElementById("topHeaderSubPill");
        const mainTitle = document.getElementById("topHeaderMainTitle");
        if (subPill) subPill.innerText = "PENILAIAN MINGGUAN 3M • " + clsName.toUpperCase();
        if (mainTitle) {
            if (stepNum === 3) {
                mainTitle.innerText = "Murid yang dinilai berbeza";
            } else if (stepNum === 4) {
                mainTitle.innerText = "Semak dan simpan";
            } else {
                mainTitle.innerText = "Borang Pentaksiran Bersepadu (Membaca, Menulis & Mengira)";
            }
        }
    }

    /* ========================================================================
       SELURUH KELAS: LANGKAH 1 (KELAS, MINGGU & PILIHAN TAJUK)
       ======================================================================== */
    function updateBatchClassDropdownCounts() {
        const clsSelect = document.getElementById("batchClassSelect");
        if (!clsSelect) return;
        Array.from(clsSelect.options).forEach(opt => {
            const clsVal = opt.value;
            const count = allStudentsData.filter(s => s.studentClass === clsVal).length;
            opt.text = clsVal + " • " + count + " murid";
        });
    }

    function updateBatchWeekDisplay() {
        const dateInp = document.getElementById("batchProgressDate");
        const lbl = document.getElementById("batchWeekLabelText");
        if (!dateInp || !dateInp.value) return;

        const parts = dateInp.value.split("-");
        if (parts.length !== 3) return;
        const d = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
        const day = d.getDay();
        const diffToMon = d.getDate() - day + (day === 0 ? -6 : 1);
        const mon = new Date(d.getFullYear(), d.getMonth(), diffToMon);
        const fri = new Date(mon.getFullYear(), mon.getMonth(), mon.getDate() + 4);

        const monthsShort = ["Jan", "Feb", "Mac", "Apr", "Mei", "Jun", "Jul", "Ogos", "Sep", "Okt", "Nov", "Dis"];
        const weekRange = mon.getDate() + " hingga " + fri.getDate() + " " + monthsShort[fri.getMonth()] + " " + fri.getFullYear();

        if (lbl) lbl.innerText = weekRange;
        if (batchCurrentStep === 4) renderBatchReviewSummary();
    }

    function shiftBatchWeek(deltaDays) {
        const dateInp = document.getElementById("batchProgressDate");
        if (!dateInp) return;
        const parts = (dateInp.value || "").split("-");
        const base = (parts.length === 3)
            ? new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10))
            : new Date();
        base.setDate(base.getDate() + deltaDays);

        const yyyy = base.getFullYear();
        const mm = String(base.getMonth() + 1).padStart(2, "0");
        const dd = String(base.getDate()).padStart(2, "0");
        dateInp.value = yyyy + "-" + mm + "-" + dd;
        updateBatchWeekDisplay();
    }

    function selectPresetTopic(domain, btnElem) {
        const input = document.getElementById("batch" + domain + "Topic");
        const topicText = btnElem.getAttribute("data-topic") || "";
        if (input) {
            input.value = topicText;
            handleTopicInputChange(domain);
        }
    }

    function clearBatchTopic(domain) {
        const input = document.getElementById("batch" + domain + "Topic");
        if (input) {
            input.value = "";
            input.focus();
            handleTopicInputChange(domain);
        }
    }

    function focusCustomTopic(domain) {
        const input = document.getElementById("batch" + domain + "Topic");
        if (input) {
            input.value = "";
            input.focus();
            handleTopicInputChange(domain);
        }
    }

    function handleTopicInputChange(domain) {
        const input = document.getElementById("batch" + domain + "Topic");
        const rowCard = document.getElementById("rowCard" + domain);
        const statusPill = document.getElementById("statusPill" + domain);
        const presetsWrap = document.getElementById("presetsWrap" + domain);
        if (!input) return;

        const val = input.value.trim();
        const hasVal = val.length > 0;

        if (rowCard) rowCard.classList.toggle("unselected", !hasVal);
        if (statusPill) {
            if (hasVal) {
                statusPill.className = "nb-badge badge-success";
                statusPill.innerHTML = "&#10003; TAJUK DIPILIH";
            } else {
                statusPill.className = "nb-badge badge-amber";
                statusPill.innerHTML = "BELUM DIPILIH";
            }
        }

        if (presetsWrap) {
            presetsWrap.querySelectorAll(".preset-pill-btn").forEach(btn => {
                const pTopic = (btn.getAttribute("data-topic") || "").trim();
                btn.classList.toggle("selected", hasVal && pTopic.toLowerCase() === val.toLowerCase());
            });
        }

        syncBatchTopicPreviews();
        updateBatchBottomBar();
    }

    function getMissingBatchTopics() {
        const missing = [];
        if (!(document.getElementById("batchReadingTopic")?.value || "").trim()) missing.push("Reading");
        if (!(document.getElementById("batchWritingTopic")?.value || "").trim()) missing.push("Writing");
        if (!(document.getElementById("batchCountingTopic")?.value || "").trim()) missing.push("Counting");
        return missing;
    }

    function syncBatchTopicPreviews() {
        const rTopic = document.getElementById("batchReadingTopic").value || "Pentaksiran Membaca";
        const wTopic = document.getElementById("batchWritingTopic").value || "Pentaksiran Menulis";
        const cTopic = document.getElementById("batchCountingTopic").value || "Pentaksiran Mengira";

        const rEl = document.getElementById("incReadingTopicPreview");
        const wEl = document.getElementById("incWritingTopicPreview");
        const cEl = document.getElementById("incCountingTopicPreview");
        if (rEl) rEl.innerText = rTopic;
        if (wEl) wEl.innerText = wTopic;
        if (cEl) cEl.innerText = cTopic;
    }

    /* ========================================================================
       SELURUH KELAS: LANGKAH 2 (STATUS MURID: SAMA / BERBEZA / TIADA)
       ======================================================================== */
    function loadBatchClassPupils() {
        const clsSelect = document.getElementById("batchClassSelect");
        if (!clsSelect) return;
        const selectedCls = clsSelect.value;

        batchClassPupils = allStudentsData.filter(s => s.studentClass === selectedCls);
        batchPupilStatusMap = {};
        batchClassPupils.forEach(s => {
            batchPupilStatusMap[s.id] = "same";
        });
        batchDifferentPupils = [];

        const classAge = batchClassPupils.length > 0 ? (batchClassPupils[0].age || 5) : 5;
        const ageLbl = document.getElementById("uniformClassAgeLbl");
        if (ageLbl) ageLbl.innerText = classAge;
        ["Reading", "Writing", "Counting"].forEach(dom => {
            const p = document.getElementById("targetPill" + dom);
            if (p) p.innerText = "SASARAN UMUR " + classAge + ": SKALA 4";
        });

        const wiz1 = document.getElementById("wizStep1Sub");
        if (wiz1) wiz1.innerText = selectedCls + " • Tajuk 3M";
        updateTopHeaderForBatchStep(batchCurrentStep);

        renderPupilStatusCards();
        renderExcludedSections();
    }

    function getStudentById(id) {
        return allStudentsData.find(s => s.id === String(id));
    }

    function getInitials(name) {
        if (!name) return "M";
        const parts = name.trim().split(/\s+/);
        if (parts.length === 1) return parts[0].substring(0, 2).toUpperCase();
        return (parts[0][0] + parts[1][0]).toUpperCase();
    }

    function getFirstName(name) {
        if (!name) return "murid";
        return name.trim().split(/\s+/)[0];
    }

    function getSameIds() {
        return batchClassPupils.filter(s => batchPupilStatusMap[s.id] === "same").map(s => s.id);
    }

    function getDifferentIds() {
        return batchClassPupils.filter(s => batchPupilStatusMap[s.id] === "different").map(s => s.id);
    }

    function getAbsentIds() {
        return batchClassPupils.filter(s => batchPupilStatusMap[s.id] === "absent").map(s => s.id);
    }

    function setPupilStatus(studentId, newStatus) {
        studentId = String(studentId);
        const oldStatus = batchPupilStatusMap[studentId];
        if (oldStatus === newStatus) return;

        batchPupilStatusMap[studentId] = newStatus;

        if (oldStatus === "different") {
            batchDifferentPupils = batchDifferentPupils.filter(p => p.studentId !== studentId);
        }

        if (newStatus === "different") {
            const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
            const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
            const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);
            batchDifferentPupils.push({
                studentId: studentId,
                expanded: true,
                reason: "Perlu sokongan tambahan",
                reading: incR,
                writing: incW,
                counting: incC,
                readingComment: "",
                writingComment: "",
                countingComment: "",
                homeRec: ""
            });
        }

        renderPupilStatusCards();
        renderExcludedSections();
    }

    function renderPupilStatusCards() {
        const grid = document.getElementById("pupilStatusGrid");
        const sameIds = getSameIds();
        const diffIds = getDifferentIds();
        const absentIds = getAbsentIds();

        const bSame = document.getElementById("countBadgeSame");
        const bDiff = document.getElementById("countBadgeDiff");
        const bAbs = document.getElementById("countBadgeAbsent");
        if (bSame) bSame.innerText = sameIds.length + " SAMA";
        if (bDiff) bDiff.innerText = diffIds.length + " BERBEZA";
        if (bAbs) bAbs.innerText = absentIds.length + " TIADA";

        if (grid) {
            if (batchClassPupils.length === 0) {
                grid.innerHTML = '<div style="grid-column:1/-1; padding:18px; text-align:center; color:#64748B; font-weight:700;">Tiada murid berdaftar dalam kelas ini.</div>';
            } else {
                grid.innerHTML = batchClassPupils.map(st => {
                    const stStatus = batchPupilStatusMap[st.id] || "same";
                    const cardCls = stStatus === "different" ? " status-different" : (stStatus === "absent" ? " status-absent" : "");
                    return '<div class="pupil-status-card' + cardCls + '">' +
                        '<div class="pupil-card-name">' + escapeHtml(st.name) + '</div>' +
                        '<div class="status-seg-group">' +
                            '<button type="button" class="seg-btn' + (stStatus === "same" ? " active-same" : "") + '" onclick="setPupilStatus(\'' + st.id + '\', \'same\')">Sama</button>' +
                            '<button type="button" class="seg-btn' + (stStatus === "different" ? " active-diff" : "") + '" onclick="setPupilStatus(\'' + st.id + '\', \'different\')">Berbeza</button>' +
                            '<button type="button" class="seg-btn' + (stStatus === "absent" ? " active-absent" : "") + '" onclick="setPupilStatus(\'' + st.id + '\', \'absent\')">Tiada</button>' +
                        '</div>' +
                    '</div>';
                }).join("");
            }
        }

        const heading = document.getElementById("uniformCardHeading");
        const emptyNotice = document.getElementById("step2EmptySameNotice");
        const rowsWrapper = document.getElementById("step2RatingRowsWrapper");
        const homeCard = document.getElementById("step2HomeCard");

        if (heading) heading.innerText = "Nilai untuk " + sameIds.length + " murid yang ikut kelas";

        if (emptyNotice && rowsWrapper && homeCard) {
            if (sameIds.length === 0) {
                emptyNotice.style.display = "block";
                rowsWrapper.style.display = "none";
                homeCard.style.display = "none";
            } else {
                emptyNotice.style.display = "none";
                rowsWrapper.style.display = "flex";
                homeCard.style.display = "block";
            }
        }

        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);

        const wiz2 = document.getElementById("wizStep2Sub");
        const wiz3 = document.getElementById("wizStep3Sub");
        const tab3 = document.getElementById("bStepTab3");
        if (wiz2) wiz2.innerText = incR + " • " + incW + " • " + incC + " untuk " + sameIds.length + " murid";
        if (wiz3) wiz3.innerText = diffIds.length === 0 ? "Jika ada • boleh dilangkau" : (diffIds.length + " murid dinilai sendiri");
        if (tab3 && batchCurrentStep !== 3) {
            tab3.classList.toggle("skippable", diffIds.length === 0);
        }

        updateBatchBottomBar();
    }

    function selectBatchIncScale(domain, val, btnElem) {
        const oldVal = parseInt(document.getElementById("inc_" + domain + "_scale").value || "4", 10);
        document.getElementById("inc_" + domain + "_scale").value = val;

        batchDifferentPupils.forEach(p => {
            if (p[domain] === oldVal) {
                p[domain] = val;
            }
        });

        const cap = capitalize(domain);
        const grid = document.getElementById("scaleGrid" + cap);
        if (grid) {
            grid.querySelectorAll(".scale-card-btn").forEach(b => b.classList.remove("selected"));
        }
        if (btnElem) {
            btnElem.classList.add("selected");
        } else if (grid) {
            const btns = grid.querySelectorAll(".scale-card-btn");
            if (btns[val - 1]) btns[val - 1].classList.add("selected");
        }

        const banner = document.getElementById("incBanner" + cap);
        if (banner) {
            if (val >= 4) {
                banner.className = "domain-target-banner ok";
                banner.innerHTML = "&#10003; Mencapai sasaran umur. Tiada makluman dihantar.";
            } else {
                banner.className = "domain-target-banner warn";
                banner.innerHTML = "&#9888; Di bawah sasaran umur (Skala " + val + "/5). Makluman kepada ibu bapa akan dihantar.";
            }
        }

        renderPupilStatusCards();
        renderExcludedSections();
    }

    function markAllUniformScale4() {
        ["reading", "writing", "counting"].forEach(dom => {
            selectBatchIncScale(dom, 4, null);
        });
    }

    /* ========================================================================
       SELURUH KELAS: LANGKAH 3 (KAD MURID BERBEZA SELARAS DENGAN LANGKAH 2)
       ======================================================================== */
    function toggleDiffPupilCard(idx) {
        if (!batchDifferentPupils[idx]) return;
        batchDifferentPupils[idx].expanded = !batchDifferentPupils[idx].expanded;
        renderExcludedSections();
    }

    function setDiffPupilScale(idx, domain, val) {
        const p = batchDifferentPupils[idx];
        if (!p) return;
        p[domain] = val;
        renderExcludedSections();
    }

    function markDiffPupilAllScale4(idx) {
        const p = batchDifferentPupils[idx];
        if (!p) return;
        p.reading = 4;
        p.writing = 4;
        p.counting = 4;
        renderExcludedSections();
    }

    function updateDiffPupilField(idx, field, val) {
        const p = batchDifferentPupils[idx];
        if (!p) return;
        p[field] = val;
    }

    function moveDiffPupilToSame(studentId) {
        setPupilStatus(studentId, "same");
    }

    function renderExcludedSections() {
        const container = document.getElementById("excludedSectionsContainer");
        const noDiffCard = document.getElementById("noDifferentCard");
        const headerCard = document.getElementById("diffStepHeaderCard");

        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);

        const rTopic = document.getElementById("batchReadingTopic")?.value || "Pentaksiran Membaca";
        const wTopic = document.getElementById("batchWritingTopic")?.value || "Pentaksiran Menulis";
        const cTopic = document.getElementById("batchCountingTopic")?.value || "Pentaksiran Mengira";

        const refR = document.getElementById("refClassReadText");
        const refW = document.getElementById("refClassWriteText");
        const refC = document.getElementById("refClassCountText");
        if (refR) refR.innerText = incR + " " + statusTitleMap[incR];
        if (refW) refW.innerText = incW + " " + statusTitleMap[incW];
        if (refC) refC.innerText = incC + " " + statusTitleMap[incC];

        if (!container) return;

        if (batchDifferentPupils.length === 0) {
            container.innerHTML = "";
            if (noDiffCard) noDiffCard.style.display = "block";
            if (headerCard) headerCard.style.display = "none";
            updateBatchBottomBar();
            return;
        }

        if (noDiffCard) noDiffCard.style.display = "none";
        if (headerCard) headerCard.style.display = "block";

        container.innerHTML = batchDifferentPupils.map((p, idx) => {
            const st = getStudentById(p.studentId);
            if (!st) return "";

            const diffDomains = [];
            if (p.reading !== incR) diffDomains.push("MEMBACA");
            if (p.writing !== incW) diffDomains.push("MENULIS");
            if (p.counting !== incC) diffDomains.push("MENGIRA");

            const isAllSameAsClass = (diffDomains.length === 0);

            let belowTargetCount = 0;
            if (p.reading < 4) belowTargetCount++;
            if (p.writing < 4) belowTargetCount++;
            if (p.counting < 4) belowTargetCount++;

            const statusBadgeHtml = isAllSameAsClass
                ? '<span class="nb-badge" style="background:#F1F5F9; color:#334155;">SAMA DENGAN KELAS</span>'
                : '<span class="nb-badge badge-purple">BERBEZA: ' + diffDomains.join(", ") + '</span>';

            const belowTargetBadgeHtml = belowTargetCount > 0
                ? '<span class="nb-badge badge-amber">' + belowTargetCount + ' DI BAWAH SASARAN</span>'
                : '';

            const foldBtnText = p.expanded ? "&#9650; Lipat" : "&#9660; Buka";

            const sameAsClassNoticeHtml = isAllSameAsClass
                ? '<div class="same-as-class-banner">' +
                      '<div style="display:flex; align-items:center; gap:10px; font-size:0.78rem; font-weight:700; color:#334155;">' +
                          '<span style="width:24px; height:24px; border-radius:8px; border:2px solid var(--border-dark); display:inline-flex; align-items:center; justify-content:center; font-weight:900;">!</span>' +
                          '<span>Nilai <strong>' + escapeHtml(st.name) + '</strong> sama dengan kelas pada ketiga-tiga domain. Pindahkan ke seragam supaya laporan lebih ringkas.</span>' +
                      '</div>' +
                      '<div style="display:flex; gap:8px; flex-wrap:wrap;">' +
                          '<button type="button" class="nb-btn nb-btn-yellow" style="padding:7px 14px; font-size:0.75rem;" onclick="moveDiffPupilToSame(\'' + st.id + '\')">Pindah ke seragam</button>' +
                          '<button type="button" class="nb-btn" style="padding:7px 14px; font-size:0.75rem;" onclick="toggleDiffPupilCard(' + idx + ')">Kekalkan berbeza</button>' +
                      '</div>' +
                  '</div>'
                : '';

            const expandedBodyHtml = p.expanded ? (
                '<div style="margin-top: 16px; padding-top: 14px; border-top: 1px solid rgba(45,52,54,0.12);">' +
                    '<div style="display:flex; justify-content:space-between; align-items:flex-end; flex-wrap:wrap; gap:12px;">' +
                        '<div style="min-width: 280px; flex: 1; max-width: 380px;">' +
                            '<label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: block; margin-bottom: 6px;">SEBAB DINILAI BERBEZA (PILIHAN)</label>' +
                            '<select class="nb-select" onchange="updateDiffPupilField(' + idx + ', \'reason\', this.value)">' +
                                '<option value="Perlu sokongan tambahan"' + (p.reason === "Perlu sokongan tambahan" ? " selected" : "") + '>Perlu sokongan tambahan</option>' +
                                '<option value="Cemerlang / lebih maju"' + (p.reason === "Cemerlang / lebih maju" ? " selected" : "") + '>Cemerlang / lebih maju</option>' +
                                '<option value="Aktiviti pemulihan individu"' + (p.reason === "Aktiviti pemulihan individu" ? " selected" : "") + '>Aktiviti pemulihan individu</option>' +
                                '<option value="Lain-lain"' + (p.reason === "Lain-lain" ? " selected" : "") + '>Lain-lain</option>' +
                            '</select>' +
                        '</div>' +

                        '<button type="button" class="nb-btn" onclick="markDiffPupilAllScale4(' + idx + ')" style="border-radius: 999px; padding: 7px 16px; font-size: 0.78rem;">' +
                            '&#10003; Tanda semua Skala 4' +
                        '</button>' +
                    '</div>' +

                    '<div class="uniform-domain-rows">' +
                        buildUniformStyleDiffRow(idx, st, "reading", "MEMBACA", "yellow", rTopic, p.reading, incR, p.readingComment, "readingComment") +
                        buildUniformStyleDiffRow(idx, st, "writing", "MENULIS", "coral", wTopic, p.writing, incW, p.writingComment, "writingComment") +
                        buildUniformStyleDiffRow(idx, st, "counting", "MENGIRA", "mint", cTopic, p.counting, incC, p.countingComment, "countingComment") +
                    '</div>' +

                    '<div class="diff-legend-row">' +
                        '<span><i class="legend-swatch-dashed"></i> Nilai kelas</span>' +
                        '<span><i class="legend-swatch-purple"></i> Nilai murid yang berbeza</span>' +
                    '</div>' +

                    '<div class="diff-home-box">' +
                        '<div style="display: flex; align-items: center; gap: 8px; margin-bottom: 8px;">' +
                            '<h4 style="font-size: 0.92rem; font-weight: 900;">Aktiviti di rumah untuk ' + escapeHtml(getFirstName(st.name)) + '</h4>' +
                            '<span class="nb-badge" style="background: #F1F5F9; color: #475569; border-color: #94A3B8;">PILIHAN</span>' +
                        '</div>' +
                        '<label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: block; margin-bottom: 6px;">' +
                            'CADANGAN UNTUK IBU BAPA (KOSONGKAN JIKA IKUT CADANGAN KELAS)' +
                        '</label>' +
                        '<textarea class="nb-textarea" rows="2" placeholder="Contoh: Latih mencubit manik kecil dengan jari telunjuk dan ibu jari." oninput="updateDiffPupilField(' + idx + ', \'homeRec\', this.value)">' + escapeHtml(p.homeRec) + '</textarea>' +
                    '</div>' +
                '</div>'
            ) : sameAsClassNoticeHtml;

            return '<div class="pupil-diff-card">' +
                '<div class="pupil-diff-header">' +
                    '<div style="display:flex; align-items:center; gap:10px; flex-wrap:wrap;">' +
                        '<span class="pupil-avatar-circle">' + escapeHtml(getInitials(st.name)) + '</span>' +
                        '<strong style="font-size:1.05rem; font-weight:900; color:var(--border-dark);">' + escapeHtml(st.name) + '</strong>' +
                        '<span style="font-size:0.75rem; font-weight:700; color:#64748B;">(' + (st.age || 5) + ' Tahun)</span>' +
                        statusBadgeHtml +
                        belowTargetBadgeHtml +
                    '</div>' +
                    '<button type="button" class="btn-fold-toggle" onclick="toggleDiffPupilCard(' + idx + ')">' + foldBtnText + '</button>' +
                '</div>' +
                expandedBodyHtml +
            '</div>';
        }).join("");

        updateBatchBottomBar();
    }

    function buildUniformStyleDiffRow(idx, st, domain, label, badgeColor, topicText, selectedVal, classVal, commentVal, commentField) {
        const isDiff = (selectedVal !== classVal);
        const ageVal = st.age || 5;

        const statusTagHtml = isDiff
            ? '<span class="diff-sub-tag is-diff">BERBEZA DARIPADA KELAS (' + classVal + ')</span>'
            : '<span class="diff-sub-tag">IKUT KELAS (' + classVal + ')</span>';

        let cardsHtml = "";
        for (let s = 1; s <= 5; s++) {
            const isSelected = (selectedVal === s);
            const isBaseline = (classVal === s && !isSelected);
            let cls = "scale-card-btn";
            if (isSelected) {
                cls += isDiff ? " selected-diff" : " selected";
            }
            if (isBaseline) {
                cls += " is-class-baseline";
            }

            const targetTag = (s === 4) ? '<span class="sc-target-tag">Sasaran</span>' : '';
            cardsHtml += '<div class="' + cls + '" onclick="setDiffPupilScale(' + idx + ', \'' + domain + '\', ' + s + ')">' +
                targetTag +
                '<span class="sc-num">' + s + '</span>' +
                '<span class="sc-lbl">' + statusTitleMap[s] + '</span>' +
            '</div>';
        }

        const bannerHtml = (selectedVal >= 4)
            ? '<div class="domain-target-banner ok">&#10003; Mencapai sasaran umur. Tiada makluman dihantar.</div>'
            : '<div class="domain-target-banner warn">&#9888; Di bawah sasaran umur (Skala ' + selectedVal + '/5). Makluman kepada ibu bapa ' + escapeHtml(getFirstName(st.name)) + ' akan dihantar.</div>';

        const commentPlaceholder = isDiff
            ? "Komen khusus untuk " + escapeHtml(getFirstName(st.name)) + " bagi " + label.toLowerCase() + "..."
            : "Komen untuk " + escapeHtml(getFirstName(st.name)) + " (kosongkan jika ikut komen kelas)";

        return '<div class="uniform-domain-row' + (isDiff ? ' is-diff-row' : '') + '">' +
            '<div>' +
                '<span class="nb-badge badge-' + badgeColor + '">' + label + '</span>' +
                '<div style="font-size: 0.85rem; font-weight: 900; color: var(--border-dark); margin-top: 8px;">' + escapeHtml(topicText) + '</div>' +
                '<div style="display:flex; flex-direction:column; align-items:flex-start; gap:5px; margin-top: 8px;">' +
                    '<span class="nb-badge badge-target">SASARAN UMUR ' + ageVal + ': SKALA 4</span>' +
                    statusTagHtml +
                '</div>' +
            '</div>' +

            '<div>' +
                '<div class="scale-card-5grid">' + cardsHtml + '</div>' +
                bannerHtml +
            '</div>' +

            '<div>' +
                '<label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: block; margin-bottom: 6px;">' +
                    'KOMEN GURU: ' + label +
                '</label>' +
                '<textarea class="nb-textarea" rows="3" placeholder="' + commentPlaceholder + '" oninput="updateDiffPupilField(' + idx + ', \'' + commentField + '\', this.value)">' + escapeHtml(commentVal) + '</textarea>' +
            '</div>' +
        '</div>';
    }

    /* ========================================================================
       SELURUH KELAS: LANGKAH 4 (SEMUA MURID DALAM SATU JADUAL + MAKLUMAN)
       ======================================================================== */
    function getBatchAlertList() {
        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);

        const alerts = [];
        batchClassPupils.forEach(st => {
            const stStatus = batchPupilStatusMap[st.id] || "same";
            if (stStatus === "absent") return;

            let r = incR, w = incW, c = incC;
            if (stStatus === "different") {
                const diffObj = batchDifferentPupils.find(p => p.studentId === st.id);
                if (diffObj) {
                    r = diffObj.reading;
                    w = diffObj.writing;
                    c = diffObj.counting;
                }
            }

            const belowList = [];
            if (r < 4) belowList.push("Membaca (Skala " + r + "/4)");
            if (w < 4) belowList.push("Menulis (Skala " + w + "/4)");
            if (c < 4) belowList.push("Mengira (Skala " + c + "/4)");

            if (belowList.length > 0) {
                alerts.push({
                    student: st,
                    belowDomainsText: belowList.join(", ")
                });
            }
        });
        return alerts;
    }

    function renderBatchReviewSummary() {
        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);

        const incReadComment = (document.querySelector('textarea[name="incReadingComment"]')?.value || "").trim();
        const incWriteComment = (document.querySelector('textarea[name="incWritingComment"]')?.value || "").trim();
        const incCountComment = (document.querySelector('textarea[name="incCountingComment"]')?.value || "").trim();
        const incHomeRec = (document.getElementById("incHomeRecommendationInput")?.value || "").trim();

        const sameIds = getSameIds();
        const diffIds = getDifferentIds();
        const alerts = getBatchAlertList();

        const bTotal = document.getElementById("revBadgeTotal");
        const bSame = document.getElementById("revBadgeSame");
        const bDiff = document.getElementById("revBadgeDiff");
        const bAlerts = document.getElementById("revBadgeAlerts");
        if (bTotal) bTotal.innerText = batchClassPupils.length + " MURID";
        if (bSame) bSame.innerText = sameIds.length + " IKUT KELAS";
        if (bDiff) bDiff.innerText = diffIds.length + " BERBEZA";
        if (bAlerts) bAlerts.innerText = alerts.length + " MAKLUMAN";

        const rowsContainer = document.getElementById("reviewOneTableRows");
        if (rowsContainer) {
            const buildScoreCell = (val, baseVal, isAbsent, commentText) => {
                if (isAbsent) {
                    return '<div class="review-domain-cell">' +
                        '<div class="review-score-cell"><span class="score-num-pill is-neutral-cell">-</span><span style="color:#64748B;">Tidak hadir</span></div>' +
                    '</div>';
                }
                const isDiff = (val !== baseVal);
                const warnIcon = (val < 4) ? ' <span style="font-size:0.85rem;">&#9888;</span>' : '';
                const commentHtml = commentText
                    ? '<div class="review-domain-comment">' + escapeHtml(commentText) + '</div>'
                    : '<div class="review-domain-comment is-empty">Tiada komen</div>';

                return '<div class="review-domain-cell">' +
                    '<div class="review-score-cell">' +
                        '<span class="score-num-pill' + (isDiff ? ' is-diff-cell' : '') + '">' + val + '</span>' +
                        '<span>' + statusTitleMap[val] + warnIcon + '</span>' +
                    '</div>' +
                    commentHtml +
                '</div>';
            };

            const buildHomeRecCell = (text, isAbsent) => {
                if (isAbsent) {
                    return '<div class="review-home-rec-cell is-empty">-</div>';
                }
                if (text) {
                    return '<div class="review-home-rec-cell">' + escapeHtml(text) + '</div>';
                }
                return '<div class="review-home-rec-cell is-empty">Tiada cadangan</div>';
            };

            // Baris pertama: Nilai kelas (DIKONGSI)
            let html = '<div class="review-table-row row-class-baseline">' +
                '<div class="review-pupil-col">' +
                    '<div class="review-pupil-name">Nilai kelas</div>' +
                    '<div class="review-status-group"><span class="nb-badge badge-yellow">DIKONGSI</span></div>' +
                '</div>' +
                buildScoreCell(incR, incR, false, incReadComment) +
                buildScoreCell(incW, incW, false, incWriteComment) +
                buildScoreCell(incC, incC, false, incCountComment) +
                buildHomeRecCell(incHomeRec, false) +
            '</div>';

            // Susun murid Sama dahulu, diikuti Berbeza, diikuti Tiada
            const orderedPupils = [
                ...batchClassPupils.filter(s => batchPupilStatusMap[s.id] === "same"),
                ...batchClassPupils.filter(s => batchPupilStatusMap[s.id] === "different"),
                ...batchClassPupils.filter(s => batchPupilStatusMap[s.id] === "absent")
            ];

            html += orderedPupils.map(st => {
                const stStatus = batchPupilStatusMap[st.id] || "same";
                if (stStatus === "absent") {
                    return '<div class="review-table-row row-absent">' +
                        '<div class="review-pupil-col">' +
                            '<div class="review-pupil-name">' + escapeHtml(st.name) + '</div>' +
                            '<div class="review-status-group"><span class="nb-badge" style="background:#F1F5F9; color:#475569; border-color:#94A3B8;">TIADA</span></div>' +
                        '</div>' +
                        buildScoreCell(0, incR, true, "") +
                        buildScoreCell(0, incW, true, "") +
                        buildScoreCell(0, incC, true, "") +
                        buildHomeRecCell("", true) +
                    '</div>';
                }

                let r = incR, w = incW, c = incC;
                let rComment = incReadComment;
                let wComment = incWriteComment;
                let cComment = incCountComment;
                let pupilHomeRec = incHomeRec;
                let hasAnyDiff = false;

                if (stStatus === "different") {
                    const diffObj = batchDifferentPupils.find(p => p.studentId === st.id);
                    if (diffObj) {
                        r = diffObj.reading;
                        w = diffObj.writing;
                        c = diffObj.counting;

                        const reasonPrefix = diffObj.reason ? "[" + diffObj.reason + "] " : "";
                        if (diffObj.readingComment && diffObj.readingComment.trim() !== "") {
                            rComment = reasonPrefix + diffObj.readingComment.trim();
                        } else if (r !== incR && diffObj.reason) {
                            rComment = "[" + diffObj.reason + "]";
                        }

                        if (diffObj.writingComment && diffObj.writingComment.trim() !== "") {
                            wComment = reasonPrefix + diffObj.writingComment.trim();
                        } else if (w !== incW && diffObj.reason) {
                            wComment = "[" + diffObj.reason + "]";
                        }

                        if (diffObj.countingComment && diffObj.countingComment.trim() !== "") {
                            cComment = reasonPrefix + diffObj.countingComment.trim();
                        } else if (c !== incC && diffObj.reason) {
                            cComment = "[" + diffObj.reason + "]";
                        }

                        if (diffObj.homeRec && diffObj.homeRec.trim() !== "") {
                            pupilHomeRec = diffObj.homeRec.trim();
                        }
                    }
                    hasAnyDiff = (r !== incR || w !== incW || c !== incC);
                }

                const hasBelowTarget = (r < 4 || w < 4 || c < 4);
                const rowClass = hasAnyDiff ? " row-diff" : "";

                let statusBadges = hasAnyDiff
                    ? '<span class="nb-badge badge-purple">BERBEZA</span>'
                    : '<span class="nb-badge badge-success">IKUT KELAS</span>';

                if (hasBelowTarget) {
                    statusBadges += '<span class="nb-badge badge-amber">MAKLUMAN</span>';
                }

                return '<div class="review-table-row' + rowClass + '">' +
                    '<div class="review-pupil-col">' +
                        '<div class="review-pupil-name">' + escapeHtml(st.name) + '</div>' +
                        '<div class="review-status-group">' + statusBadges + '</div>' +
                    '</div>' +
                    buildScoreCell(r, incR, false, rComment) +
                    buildScoreCell(w, incW, false, wComment) +
                    buildScoreCell(c, incC, false, cComment) +
                    buildHomeRecCell(pupilHomeRec, false) +
                '</div>';
            }).join("");

            rowsContainer.innerHTML = html;
        }

        // Pratonton Makluman ke Portal Ibu Bapa
        const alertBadge = document.getElementById("alertCardCountBadge");
        const alertEmpty = document.getElementById("parentAlertEmptyBox");
        const alertList = document.getElementById("parentAlertPreviewList");

        if (alertBadge) alertBadge.innerText = alerts.length + " MAKLUMAN";

        if (alertEmpty && alertList) {
            if (alerts.length === 0) {
                alertEmpty.style.display = "block";
                alertList.innerHTML = "";
            } else {
                alertEmpty.style.display = "none";
                alertList.innerHTML = alerts.map(a => {
                    const st = a.student;
                    const ageVal = st.age || 5;
                    return '<div class="parent-alert-item">' +
                        '<div class="parent-alert-left">' +
                            '<div class="alert-warn-icon-box">&#9888;</div>' +
                            '<div>' +
                                '<div style="display:flex; align-items:center; gap:8px; flex-wrap:wrap; margin-bottom:4px;">' +
                                    '<strong style="font-size:0.88rem; font-weight:900; color:var(--border-dark);">Makluman: ' + escapeHtml(st.name) + ' (Umur ' + ageVal + ' Tahun)</strong>' +
                                    '<span class="nb-badge badge-warning">DI BAWAH SASARAN UMUR</span>' +
                                '</div>' +
                                '<p style="font-size:0.75rem; color:#475569; font-weight:600; line-height:1.45;">' +
                                    'Bagi murid berumur <strong>' + ageVal + ' tahun</strong>, pencapaian disasarkan pada <strong>Skala 4</strong>. Domain belum mencapai sasaran: <strong>' + escapeHtml(a.belowDomainsText) + '</strong>.<br>' +
                                    'Notifikasi ini akan dimasukkan ke portal ibu bapa bersama komen guru dan aktiviti rumah.' +
                                '</p>' +
                            '</div>' +
                        '</div>' +
                        '<div class="parent-send-pill">' +
                            '<span class="parent-send-check">&#10003;</span>' +
                            '<span>Hantar kepada ibu bapa</span>' +
                        '</div>' +
                    '</div>';
                }).join("");
            }
        }
    }

    function goToBatchStep(stepNum) {
        if (stepNum > 1) {
            const missing = getMissingBatchTopics();
            if (missing.length > 0) {
                const firstMissingInput = document.getElementById("batch" + missing[0] + "Topic");
                if (firstMissingInput) firstMissingInput.focus();
                updateBatchBottomBar();
                return;
            }
        }

        // Langkau Langkah 3 jika tiada murid ditandakan "Berbeza"
        if (stepNum === 3 && getDifferentIds().length === 0) {
            return;
        }

        batchCurrentStep = stepNum;
        updateTopHeaderForBatchStep(stepNum);
        syncBatchTopicPreviews();

        const hasDiffPupils = getDifferentIds().length > 0;

        for (let i = 1; i <= 4; i++) {
            const panel = document.getElementById("batchPanel" + i);
            const tab = document.getElementById("bStepTab" + i);
            const circle = document.getElementById("bStepCircle" + i);

            if (panel) {
                panel.classList.toggle("active", i === stepNum);
            }
            if (tab) {
                tab.classList.remove("active", "completed", "skippable");
                if (i === 3 && !hasDiffPupils) {
                    tab.classList.add("skippable");
                    if (circle) circle.innerText = "3";
                } else if (i === stepNum) {
                    tab.classList.add("active");
                    if (circle) circle.innerText = i;
                } else if (i < stepNum) {
                    tab.classList.add("completed");
                    if (circle) circle.innerHTML = "&#10003;";
                } else {
                    if (circle) circle.innerText = i;
                }
            }
        }

        if (stepNum === 3) {
            renderExcludedSections();
        } else if (stepNum === 4) {
            renderBatchReviewSummary();
        }

        updateBatchBottomBar();
    }

    function nextBatchStep() {
        if (batchCurrentStep < 4) {
            if (batchCurrentStep === 2 && getDifferentIds().length === 0) {
                goToBatchStep(4);
            } else {
                goToBatchStep(batchCurrentStep + 1);
            }
            document.getElementById("batchWizardBar").scrollIntoView({ behavior: "smooth", block: "nearest" });
        }
    }

    function prevBatchStep() {
        if (batchCurrentStep > 1) {
            if (batchCurrentStep === 4 && getDifferentIds().length === 0) {
                goToBatchStep(2);
            } else {
                goToBatchStep(batchCurrentStep - 1);
            }
            document.getElementById("batchWizardBar").scrollIntoView({ behavior: "smooth", block: "nearest" });
        }
    }

    function updateBatchBottomBar() {
        const btnPrev = document.getElementById("btnBatchPrev");
        const btnCancel = document.getElementById("btnBatchCancel");
        const btnNext = document.getElementById("btnBatchNext");
        const btnSubmit = document.getElementById("btnBatchSubmit");
        const statusTxt = document.getElementById("batchBottomStatusText");
        const statusIcon = document.getElementById("batchBottomIcon");

        if (btnPrev) btnPrev.style.display = (batchCurrentStep > 1) ? "inline-flex" : "none";
        if (btnCancel) btnCancel.style.display = (batchCurrentStep === 1) ? "inline-flex" : "none";

        const missingTopics = getMissingBatchTopics();
        const sameCount = getSameIds().length;
        const diffCount = getDifferentIds().length;
        const totalAttending = sameCount + diffCount;
        const clsName = document.getElementById("batchClassSelect") ? document.getElementById("batchClassSelect").value : "";
        const weekRangeStr = document.getElementById("batchWeekLabelText")?.innerText || "";

        const incR = parseInt(document.getElementById("inc_reading_scale")?.value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale")?.value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale")?.value || "4", 10);

        if (statusTxt) {
            if (batchCurrentStep === 1 && missingTopics.length > 0) {
                const malayMissing = missingTopics.map(d => domainMalayMap[d] || d).join(", ");
                statusTxt.innerHTML = '<strong style="color:#B45309;">Pilih tajuk ' + malayMissing + ' untuk teruskan.</strong>';
                if (statusIcon) statusIcon.style.color = "#D97706";
            } else if (batchCurrentStep === 3 && batchDifferentPupils.length > 0) {
                const summaryParts = batchDifferentPupils.map(p => {
                    const st = getStudentById(p.studentId);
                    const sName = st ? st.name : "Murid";
                    let dCnt = 0;
                    if (p.reading !== incR) dCnt++;
                    if (p.writing !== incW) dCnt++;
                    if (p.counting !== incC) dCnt++;
                    return dCnt > 0
                        ? ('<strong>' + escapeHtml(sName) + ':</strong> ' + dCnt + ' domain berbeza.')
                        : ('<strong>' + escapeHtml(sName) + ':</strong> sama dengan kelas.');
                });
                statusTxt.innerHTML = '<div>' + summaryParts.join(' ') + '</div>' +
                    '<div style="font-size:0.7rem; color:#64748B; font-weight:600; margin-top:2px;">Langkah ini dilangkau jika semua murid ikut nilai kelas.</div>';
                if (statusIcon) statusIcon.style.color = "#059669";
            } else if (batchCurrentStep === 4) {
                const alertCount = getBatchAlertList().length;
                statusTxt.innerHTML = '<div><strong>Sedia disimpan: ' + totalAttending + ' rekod, ' + alertCount + ' makluman.</strong></div>' +
                    '<div style="font-size:0.7rem; color:#64748B; font-weight:600; margin-top:2px;">Kelas ' + escapeHtml(clsName) + ' • ' + escapeHtml(weekRangeStr) + ' • Dinilai oleh ' + escapeHtml(assessorFullName) + '</div>';
                if (statusIcon) statusIcon.style.color = "#059669";
            } else {
                statusTxt.innerHTML = 'Kelas <strong>' + escapeHtml(clsName) + '</strong>: <strong>' + sameCount + '</strong> ikut kelas, <strong>' + diffCount + '</strong> dinilai berbeza.';
                if (statusIcon) statusIcon.style.color = "var(--purple-accent)";
            }
        }

        if (batchCurrentStep < 4) {
            if (btnNext) {
                btnNext.style.display = "inline-flex";
                btnNext.disabled = (batchCurrentStep === 1 && missingTopics.length > 0);
                const lbl = document.getElementById("btnBatchNextLabel");
                if (lbl) {
                    if (batchCurrentStep === 1) lbl.innerText = "Seterusnya: Nilai kelas";
                    else if (batchCurrentStep === 2) lbl.innerText = diffCount > 0 ? ("Seterusnya: Murid berbeza (" + diffCount + ")") : "Seterusnya: Semak dan simpan";
                    else if (batchCurrentStep === 3) lbl.innerText = "Seterusnya: Semak dan simpan";
                }
            }
            if (btnSubmit) btnSubmit.style.display = "none";
        } else {
            if (btnNext) btnNext.style.display = "none";
            if (btnSubmit) {
                btnSubmit.style.display = "inline-flex";
                btnSubmit.disabled = (totalAttending === 0);
                const lbl = document.getElementById("btnBatchSubmitLabel");
                if (lbl) lbl.innerText = "Simpan " + totalAttending + " rekod";
            }
        }
    }

    function prepareBatchSubmission() {
        const sameIds = getSameIds();
        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);

        const autoMergedSameIds = [];
        const trueDiffPupils = [];

        batchDifferentPupils.forEach(p => {
            const hasCustomDomainComment = (p.readingComment && p.readingComment.trim() !== "") ||
                                           (p.writingComment && p.writingComment.trim() !== "") ||
                                           (p.countingComment && p.countingComment.trim() !== "") ||
                                           (p.homeRec && p.homeRec.trim() !== "");

            if (p.reading === incR && p.writing === incW && p.counting === incC && !hasCustomDomainComment) {
                autoMergedSameIds.push(p.studentId);
            } else {
                trueDiffPupils.push(p);
            }
        });

        const finalSameIds = sameIds.concat(autoMergedSameIds);
        const totalAttending = finalSameIds.length + trueDiffPupils.length;

        if (totalAttending === 0) {
            alert("Tiada murid hadir dipilih untuk disimpan (semua ditandakan Tiada).");
            return false;
        }

        const form = document.getElementById("batchProgressForm");
        form.querySelectorAll(".dynamic-sec-input").forEach(el => el.remove());

        document.getElementById("includedStudentIDsInput").value = finalSameIds.join(",");
        document.getElementById("excludedSectionCountInput").value = String(trueDiffPupils.length);

        trueDiffPupils.forEach((p, idx) => {
            const reasonPrefix = p.reason ? "[" + p.reason + "] " : "";
            const readComm = (p.readingComment && p.readingComment.trim() !== "")
                ? (reasonPrefix + p.readingComment.trim())
                : (p.reading !== incR && p.reason ? "[" + p.reason + "]" : "");
            const writeComm = (p.writingComment && p.writingComment.trim() !== "")
                ? (reasonPrefix + p.writingComment.trim())
                : (p.writing !== incW && p.reason ? "[" + p.reason + "]" : "");
            const countComm = (p.countingComment && p.countingComment.trim() !== "")
                ? (reasonPrefix + p.countingComment.trim())
                : (p.counting !== incC && p.reason ? "[" + p.reason + "]" : "");

            appendHiddenInput(form, "secStudentIDs_" + idx, p.studentId);
            appendHiddenInput(form, "secReadingRating_" + idx, String(p.reading));
            appendHiddenInput(form, "secReadingComment_" + idx, readComm);
            appendHiddenInput(form, "secWritingRating_" + idx, String(p.writing));
            appendHiddenInput(form, "secWritingComment_" + idx, writeComm);
            appendHiddenInput(form, "secCountingRating_" + idx, String(p.counting));
            appendHiddenInput(form, "secCountingComment_" + idx, countComm);
            appendHiddenInput(form, "secHomeRecommendation_" + idx, p.homeRec || "");
        });

        return true;
    }

    function appendHiddenInput(form, name, value) {
        const inp = document.createElement("input");
        inp.type = "hidden";
        inp.name = name;
        inp.value = value;
        inp.className = "dynamic-sec-input";
        form.appendChild(inp);
    }

    function escapeHtml(str) {
        if (!str) return "";
        return String(str)
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;");
    }

    /* ========================================================================
       FUNGSI SEORANG MURID (INDIVIDUAL PUPIL)
       ======================================================================== */
    function getMondayOfWeek(dateStr) {
        const parts = dateStr.split("-");
        if (parts.length !== 3) return null;
        const d = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
        const day = d.getDay();
        const diff = d.getDate() - day + (day === 0 ? -6 : 1);
        const monday = new Date(d.setDate(diff));
        monday.setHours(0, 0, 0, 0);
        return monday.getTime();
    }

    function formatDisplayDate(dateStr) {
        const parts = dateStr.split("-");
        if (parts.length !== 3) return dateStr;
        return parts[2] + "/" + parts[1] + "/" + parts[0];
    }

    function checkWeeklyDuplicate() {
        const studentId = document.getElementById("formStudentID").value;
        const selectedDate = document.getElementById("progressDateInput").value;
        const warnBox = document.getElementById("weeklyWarningBox");
        const warnText = document.getElementById("weeklyWarningText");

        if (!studentId || !selectedDate || !warnBox) return;

        const dates = existingDatesByStudent[studentId] || [];
        const selectedWeekMonday = getMondayOfWeek(selectedDate);
        if (selectedWeekMonday === null) {
            warnBox.style.display = "none";
            return;
        }

        const matchingDates = dates.filter(d => {
            if (isCurrentlyEditMode && d === originalEditDate) return false;
            return getMondayOfWeek(d) === selectedWeekMonday;
        });

        if (matchingDates.length > 0) {
            const formattedList = matchingDates.map(d => "<strong>" + formatDisplayDate(d) + "</strong>").join(", ");
            const latestExistingDate = matchingDates[0];

            warnText.innerHTML =
                "Guru telah mencipta rekod pentaksiran untuk murid ini dalam minggu yang sama pada tarikh " +
                formattedList + ". Anda masih boleh menyimpan rekod baharu ini, atau " +
                "<a href='${pageContext.request.contextPath}/createProgress.jsp?studentId=" + studentId +
                "&reportDate=" + latestExistingDate + "' style='color:#B91C1C; font-weight:900; text-decoration:underline;'>kemas kini rekod sedia ada</a>.";

            warnBox.style.display = "block";
        } else {
            warnBox.style.display = "none";
        }
    }

    function goToStep(stepNum) {
        if (stepNum > maxUnlockedStep) {
            const btnNext = document.getElementById("btnNextStep");
            if (btnNext) {
                btnNext.style.transform = "scale(1.05)";
                setTimeout(() => { btnNext.style.transform = ""; }, 180);
            }
            return;
        }

        currentStep = stepNum;

        for (let i = 1; i <= 4; i++) {
            const panel = document.getElementById("stepPanel" + i);
            const tab = document.getElementById("stepTab" + i);
            const circle = document.getElementById("stepCircle" + i);
            const prevCard = document.getElementById("prevCard" + i);
            const isLocked = i > maxUnlockedStep;

            if (panel) panel.classList.toggle("active", i === stepNum);
            if (prevCard) prevCard.classList.toggle("locked", isLocked);

            if (tab) {
                tab.classList.remove("active", "completed", "locked");
                if (isLocked) {
                    tab.classList.add("locked");
                    if (circle) circle.innerText = i;
                } else if (i === stepNum) {
                    tab.classList.add("active");
                    if (circle) circle.innerText = i;
                } else if (i < maxUnlockedStep) {
                    tab.classList.add("completed");
                    if (circle) circle.innerHTML = "&#10003;";
                } else {
                    if (circle) circle.innerText = i;
                }
            }
        }

        const btnPrev = document.getElementById("btnPrevStep");
        const btnCancel = document.getElementById("btnCancelForm");
        const btnNext = document.getElementById("btnNextStep");
        const btnFinal = document.getElementById("btnFinalSubmit");

        if (btnPrev) btnPrev.style.display = (stepNum > 1) ? "inline-flex" : "none";
        if (btnCancel) btnCancel.style.display = (stepNum === 1) ? "inline-flex" : "none";

        if (stepNum < 4) {
            if (btnNext) {
                btnNext.style.display = "inline-flex";
                document.getElementById("btnNextLabel").innerText = stepNextNames[stepNum];
            }
            if (btnFinal) btnFinal.style.display = "none";
        } else {
            if (btnNext) btnNext.style.display = "none";
            if (btnFinal) btnFinal.style.display = "inline-flex";
        }
    }

    function nextStep() {
        if (currentStep < 4) {
            if (currentStep + 1 > maxUnlockedStep) {
                maxUnlockedStep = currentStep + 1;
            }
            goToStep(currentStep + 1);
            document.getElementById("stepWizardBar").scrollIntoView({ behavior: "smooth", block: "nearest" });
        }
    }

    function prevStep() {
        if (currentStep > 1) {
            goToStep(currentStep - 1);
            document.getElementById("stepWizardBar").scrollIntoView({ behavior: "smooth", block: "nearest" });
        }
    }

    function filterStudentsByClass(preserveInitial) {
        const selectedClass = document.getElementById("classSelect").value;
        const studentSelect = document.getElementById("studentSelect");
        const targetId = preserveInitial ? document.getElementById("formStudentID").value : studentSelect.value;

        studentSelect.innerHTML = "";

        const filtered = allStudentOptions.filter(st =>
            selectedClass === "ALL" || st.studentClass === selectedClass
        );

        if (filtered.length === 0) {
            const emptyOpt = document.createElement("option");
            emptyOpt.value = "";
            emptyOpt.text = "Tiada murid berdaftar dalam kelas ini";
            studentSelect.appendChild(emptyOpt);
            document.getElementById("formStudentID").value = "";
            document.getElementById("lblParent").innerText = "-";
            checkWeeklyDuplicate();
            return;
        }

        filtered.forEach(st => {
            const opt = document.createElement("option");
            opt.value = st.value;
            opt.text = st.text;
            opt.setAttribute("data-class", st.studentClass);
            opt.setAttribute("data-age", st.age);
            opt.setAttribute("data-parent", st.parent);
            if (st.value === targetId) {
                opt.selected = true;
            }
            studentSelect.appendChild(opt);
        });

        updateStudentContext(studentSelect);
    }

    function updateStudentContext(selectElem) {
        if (!selectElem || selectElem.selectedIndex < 0) return;
        const selectedOpt = selectElem.options[selectElem.selectedIndex];
        const age = selectedOpt.getAttribute("data-age") || "5";

        document.getElementById("formStudentID").value = selectElem.value;
        document.getElementById("lblParent").innerText = selectedOpt.getAttribute("data-parent") || "-";
        document.getElementById("lblTargetAge").innerText =
            "SASARAN UMUR " + age + " TAHUN: SKALA 4: MAHIR";
        const prevAge = document.getElementById("lblPreviewAge");
        if (prevAge) prevAge.innerText = age + " tahun";

        updateLivePreview();
        checkWeeklyDuplicate();
    }

    function selectScale(domain, val, colorTheme, btnElem) {
        document.getElementById(domain + '_scale').value = val;
        document.getElementById('lbl' + capitalize(domain) + 'Scale').innerText = val;
        document.getElementById('lbl' + capitalize(domain) + 'Status').innerText = statusTextMap[val];
        document.getElementById('lbl' + capitalize(domain) + 'Axis').innerText = (val * 2) + '.0';

        const parent = btnElem.closest('.scale-grid');
        parent.querySelectorAll('.scale-btn').forEach(b => {
            b.classList.remove('active-yellow', 'active-coral', 'active-mint');
        });
        btnElem.classList.add('active-' + colorTheme);

        updateLivePreview();
    }

    function updateLivePreview() {
        const studentSelect = document.getElementById("studentSelect");
        let age = "5";
        if (studentSelect && studentSelect.selectedIndex >= 0) {
            age = studentSelect.options[studentSelect.selectedIndex].getAttribute("data-age") || "5";
        }

        const malayDomDefault = { reading: "Membaca", writing: "Menulis", counting: "Mengira" };
        let hasGap = false;

        ['reading', 'writing', 'counting'].forEach(dom => {
            const cap = capitalize(dom);
            const topic = document.getElementById(dom + 'Topic').value;
            const scale = parseInt(document.getElementById(dom + '_scale').value || "4", 10);

            document.getElementById('prev' + cap + 'Title').innerText = topic || ('Pentaksiran ' + malayDomDefault[dom]);
            document.getElementById('prev' + cap + 'Scale').innerText = 'Skala ' + scale + '/5';
            document.getElementById('prev' + cap + 'Radar').innerText = (scale * 2) + '/10';
            const statusEl = document.getElementById('prev' + cap + 'StatusTxt');
            if (statusEl) statusEl.innerText = statusTextMap[scale];

            const prevBadge = document.getElementById('prev' + cap + 'Badge');
            const benchBox = document.getElementById(dom + 'BenchmarkBox');
            const benchText = document.getElementById(dom + 'BenchmarkText');
            const benchBadge = document.getElementById(dom + 'BenchmarkBadge');

            if (scale >= 4) {
                if (prevBadge) {
                    prevBadge.className = 'nb-badge badge-success';
                    prevBadge.innerText = 'CAPAI SASARAN';
                }
                if (benchBox) benchBox.className = 'benchmark-box ok';
                if (benchText) benchText.innerText = 'Mencapai Penanda Aras Umur (Skala 4: Mahir)';
                if (benchBadge) {
                    benchBadge.className = 'nb-badge badge-success';
                    benchBadge.innerText = 'Sasaran Tercapai';
                }
            } else {
                hasGap = true;
                const gap = 4 - scale;
                if (prevBadge) {
                    prevBadge.className = 'nb-badge badge-warning';
                    prevBadge.innerText = 'PERLU BIMBINGAN';
                }
                if (benchBox) benchBox.className = 'benchmark-box alert';
                if (benchText) {
                    benchText.innerHTML = '<strong>AMARAN JURANG PERKEMBANGAN (MAKLUMAN GURU &amp; IBU BAPA)</strong><br>' +
                        '<span style="font-weight:600;">Murid berumur ' + age + ' tahun disasarkan mencapai Skala 4: Mahir. Skor semasa (Skala ' + scale + ') memerlukan bimbingan intervensi.</span>';
                }
                if (benchBadge) {
                    benchBadge.className = 'nb-badge badge-warning';
                    benchBadge.innerText = 'Jurang -' + gap + ' Skala';
                }
            }
        });

        const bottomText = document.getElementById('bottomStatusText');
        const bottomIcon = document.getElementById('bottomStatusIcon');
        if (bottomText) {
            if (hasGap) {
                bottomText.innerHTML = '<strong style="color:#BE123C;">Peringatan:</strong> Terdapat skor di bawah sasaran umur ' + age + ' tahun.';
                if (bottomIcon) bottomIcon.style.color = '#E11D48';
            } else {
                bottomText.innerText = 'Semua skor mencapai penanda aras umur (Skala 4: Mahir).';
                if (bottomIcon) bottomIcon.style.color = 'var(--purple-accent)';
            }
        }
    }

    function capitalize(str) {
        return str.charAt(0).toUpperCase() + str.slice(1);
    }
</script>

<jsp:include page="icons.jsp" />
</body>
</html>