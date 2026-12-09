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
            // 1. Dapatkan senarai murid & kelas dari Oracle (JOIN CLASS & PARENT)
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
                        sclass = "Kindergarten 3B";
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

            // 2. Dapatkan semua tarikh pentaksiran sedia ada bagi setiap murid (Format: YYYY-MM-DD)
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

            // 3. Semak Mod Edit berdasarkan parameter reportDate (Format URL: yyyy-MM-dd)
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
        studentClassMap.put(301, "Kindergarten 3B");
        oracleClasses.add("Kindergarten 3B");
        oracleStudents.add(initialStudent);
    }

    int initialStudentId = initialStudent.getStudentID();
    String initialClass = studentClassMap.getOrDefault(initialStudentId, "Kindergarten 3B");
    int initialAge = initialStudent.getStudentAge();
    String initialParent = parentNameMap.getOrDefault(initialStudentId, "-");

    String todayDate = new java.text.SimpleDateFormat("yyyy-MM-dd").format(new java.util.Date());
    String formDateVal = isEditMode ? editReportDate.trim() : todayDate;

    String defaultAssessor = (session.getAttribute("teacherName") != null && !session.getAttribute("teacherName").toString().isEmpty())
            ? session.getAttribute("teacherName").toString()
            : ((session.getAttribute("userName") != null && !session.getAttribute("userName").toString().isEmpty())
                ? session.getAttribute("userName").toString() : "Ms. Clara Davis");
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

    String[] statusNames = {"", "NOT STARTED", "EMERGING", "DEVELOPING", "PROFICIENT", "MASTERED"};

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
    <title><%= isEditMode ? "Kemaskini Rekod Pentaksiran" : "Comprehensive Assessment Form" %> - Keedsflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/createProgress.css?">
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

<!-- TOP HEADER CARD (IKUT DEMO SEBIJIK) -->
                <div class="demo-header-card">
                    <div class="demo-header-left">
                        <a href="${pageContext.request.contextPath}/ProgressServlet?studentId=${initialStudentId}" class="btn-back-pill">
                            <%= IconUtil.icon("ArrowLeft", "icon-xs") %>
                            <span>Back</span>
                        </a>

                        <div class="demo-header-divider"></div>

                        <div class="demo-title-block">
                            <div class="demo-badges-row">
                                <span class="demo-sub-pill">
                                    <%= isEditMode ? "MOD KEMASKINI REKOD PENTAKSIRAN" : "INTEGRATED KSPK ASSESSMENT" %>
                                </span>
                            </div>
                            <h1 class="demo-main-title">
                                <%= isEditMode ? "Kemaskini Rekod Pentaksiran (" + editReportDate.trim() + ")" : "Comprehensive Assessment Form (Reading, Writing & Counting)" %>
                            </h1>
                        </div>
                    </div>

                    <div class="demo-assessor-tag">
                        Assessor: <strong><%= formAssessorVal %></strong>
                    </div>
                </div>

                <!-- ASSESSMENT ENTRY MODE SELECTOR CARD -->
                <% if (!isEditMode) { %>
                <div class="entry-mode-card">
                    <div>
                        <div style="font-size: 0.68rem; font-weight: 900; text-transform: uppercase; color: #7C3AED; letter-spacing: 0.5px;">
                            ASSESSMENT ENTRY MODE
                        </div>
                        <div id="entryModeSubtitle" style="font-size: 0.8rem; font-weight: 600; color: #475569; margin-top: 3px;">
                            1) Set 3-domain topics &rarr; 2) Choose class &amp; Include/Exclude &rarr; 3) Rate Included pupils &rarr; 4) Rate Excluded pupils.
                        </div>
                    </div>

                    <div class="mode-switch-group">
                        <button type="button" class="mode-switch-btn active" id="btnModeBatch" onclick="switchFormMode('batch')">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
                            <span>Whole Class Batch</span>
                        </button>
                        <button type="button" class="mode-switch-btn" id="btnModeIndividual" onclick="switchFormMode('individual')">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
                            <span>Individual Pupil</span>
                        </button>
                    </div>
                </div>
                <% } %>

                <!-- ======================================================================
                     MOD A: WHOLE CLASS BATCH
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
                                <div class="step-pill-title">3-Domain Topics</div>
                                <div class="step-pill-sub">Shared topic for whole class</div>
                            </div>
                        </button>

                        <button type="button" class="step-pill-btn" id="bStepTab2" onclick="goToBatchStep(2)">
                            <span class="step-num-circle" id="bStepCircle2">2</span>
                            <div>
                                <div class="step-pill-title">Class &amp; Include/Exclude</div>
                                <div class="step-pill-sub" id="wizStep2Sub">0 Include • 0 Exclude</div>
                            </div>
                        </button>

                        <button type="button" class="step-pill-btn" id="bStepTab3" onclick="goToBatchStep(3)">
                            <span class="step-num-circle" id="bStepCircle3">3</span>
                            <div>
                                <div class="step-pill-title">Uniform Class Rating</div>
                                <div class="step-pill-sub" id="wizStep3Sub">Rate 0 included pupil(s)</div>
                            </div>
                        </button>

                        <button type="button" class="step-pill-btn" id="bStepTab4" onclick="goToBatchStep(4)">
                            <span class="step-num-circle" id="bStepCircle4">4</span>
                            <div>
                                <div class="step-pill-title">Rate Excluded Pupils</div>
                                <div class="step-pill-sub" id="wizStep4Sub">0 pupils excluded</div>
                            </div>
                        </button>
                    </div>

<!-- STEP 1: CHOOSE WEEKLY TOPICS FOR 3 DOMAINS (SHARED ACROSS CLASS) -->
                    <div class="nb-card step-panel active" id="batchPanel1">
                        <div>
                            <span class="nb-badge badge-yellow">STEP 1</span>
                            <h2 style="font-size: 1.15rem; font-weight: 900; margin-top: 8px;">Choose Weekly Topics for 3 Domains (Shared Across Class)</h2>
                            <p style="font-size: 0.78rem; color: #64748B; font-weight: 600; margin-top: 2px;">
                                Topics chosen here apply to all pupils in the class (both Included and Excluded pupils).
                            </p>
                        </div>

                        <div class="demo-topic-rows">
                            <!-- ROW 1: READING TOPIC -->
                            <div class="demo-topic-row-card">
                                <div class="demo-topic-row-left">
                                    <div style="display: flex; justify-content: space-between; align-items: center;">
                                        <span class="nb-badge badge-yellow">
                                            <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                            <span>READING</span>
                                        </span>
                                        <button type="button" class="btn-reset-mini" onclick="setBatchTopic('batchReadingTopic', 'Penguasaan Fonik & Pengecaman Bunyi Huruf (Phonics)')">
                                            &#8634; Reset
                                        </button>
                                    </div>
                                    <label style="font-size: 0.75rem; font-weight: 900;">Reading Topic <span style="color:red;">*</span></label>
                                    <input type="text" name="batchReadingTopic" id="batchReadingTopic" class="nb-input"
                                           value="Penguasaan Fonik & Pengecaman Bunyi Huruf (Phonics)" oninput="syncBatchTopicPreviews()" required>
                                </div>

                                <div class="demo-topic-row-right">
                                    <div style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase;">QUICK TOPIC PRESETS</div>
                                    <div class="preset-stack">
                                        <button type="button" class="preset-row-btn" onclick="setBatchTopic('batchReadingTopic', 'Penguasaan Fonik & Pengecaman Bunyi Huruf (Phonics)')">
                                            Penguasaan Fonik &amp; Pengecaman Bunyi Huruf (Phonics)
                                        </button>
                                        <button type="button" class="preset-row-btn" onclick="setBatchTopic('batchReadingTopic', 'Kelancaran Membaca & Pemahaman Teks Bergambar')">
                                            Kelancaran Membaca &amp; Pemahaman Teks Bergambar
                                        </button>
                                    </div>
                                </div>
                            </div>

                            <!-- ROW 2: WRITING TOPIC -->
                            <div class="demo-topic-row-card">
                                <div class="demo-topic-row-left">
                                    <div style="display: flex; justify-content: space-between; align-items: center;">
                                        <span class="nb-badge badge-coral">
                                            <%= IconUtil.icon("PenTool", "icon-xs") %>
                                            <span>WRITING</span>
                                        </span>
                                        <button type="button" class="btn-reset-mini" onclick="setBatchTopic('batchWritingTopic', 'Kawalan Motor Halus & Genggaman Pensel (Tripod Grip)')">
                                            &#8634; Reset
                                        </button>
                                    </div>
                                    <label style="font-size: 0.75rem; font-weight: 900;">Writing Topic <span style="color:red;">*</span></label>
                                    <input type="text" name="batchWritingTopic" id="batchWritingTopic" class="nb-input"
                                           value="Kawalan Motor Halus & Genggaman Pensel (Tripod Grip)" oninput="syncBatchTopicPreviews()" required>
                                </div>

                                <div class="demo-topic-row-right">
                                    <div style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase;">QUICK TOPIC PRESETS</div>
                                    <div class="preset-stack">
                                        <button type="button" class="preset-row-btn" onclick="setBatchTopic('batchWritingTopic', 'Kawalan Motor Halus & Genggaman Pensel (Tripod Grip)')">
                                            Kawalan Motor Halus &amp; Genggaman Pensel (Tripod Grip)
                                        </button>
                                        <button type="button" class="preset-row-btn" onclick="setBatchTopic('batchWritingTopic', 'Pembentukan Huruf & Penulisan Nama Sendiri')">
                                            Pembentukan Huruf &amp; Penulisan Nama Sendiri
                                        </button>
                                    </div>
                                </div>
                            </div>

                            <!-- ROW 3: COUNTING TOPIC -->
                            <div class="demo-topic-row-card">
                                <div class="demo-topic-row-left">
                                    <div style="display: flex; justify-content: space-between; align-items: center;">
                                        <span class="nb-badge badge-mint">
                                            <%= IconUtil.icon("Hash", "icon-xs") %>
                                            <span>COUNTING</span>
                                        </span>
                                        <button type="button" class="btn-reset-mini" onclick="setBatchTopic('batchCountingTopic', 'Pengecaman Nombor & Pembilangan Objek (1-30)')">
                                            &#8634; Reset
                                        </button>
                                    </div>
                                    <label style="font-size: 0.75rem; font-weight: 900;">Counting Topic <span style="color:red;">*</span></label>
                                    <input type="text" name="batchCountingTopic" id="batchCountingTopic" class="nb-input"
                                           value="Pengecaman Nombor & Pembilangan Objek (1-30)" oninput="syncBatchTopicPreviews()" required>
                                </div>

                                <div class="demo-topic-row-right">
                                    <div style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase;">QUICK TOPIC PRESETS</div>
                                    <div class="preset-stack">
                                        <button type="button" class="preset-row-btn" onclick="setBatchTopic('batchCountingTopic', 'Pengecaman Nombor & Pembilangan Objek (1-30)')">
                                            Pengecaman Nombor &amp; Pembilangan Objek (1-30)
                                        </button>
                                        <button type="button" class="preset-row-btn" onclick="setBatchTopic('batchCountingTopic', 'Operasi Asas Matematik & Pengukuran Bentuk Geometri')">
                                            Operasi Asas Matematik &amp; Pengukuran Bentuk Geometri
                                        </button>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- STEP 2: CLASS & INCLUDE / EXCLUDE PUPILS -->
                    <div class="step-panel" id="batchPanel2" style="display: none; flex-direction: column; gap: 18px;">
                        <div class="nb-card">
                            <div style="display: flex; justify-content: space-between; align-items: center;">
                                <h2 style="font-size: 1.05rem; font-weight: 900;">Assessment Entry Mode</h2>
                                <span class="nb-badge badge-purple">STEP 2</span>
                            </div>

                            <div class="step2-top-grid">
                                <!-- Class -->
                                <div class="step2-meta-box" style="display: flex; gap: 12px; align-items: flex-start;">
                                    <div style="width: 42px; height: 42px; background: var(--yellow-accent); border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; box-shadow: var(--shadow-sm); margin-top: 4px;">
                                        <%= IconUtil.icon("Smile", "icon-md") %>
                                    </div>
                                    <div style="flex-grow: 1; display: flex; flex-direction: column; gap: 8px;">
                                        <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase;">CLASS</label>
                                        <select id="batchClassSelect" class="nb-select" onchange="loadBatchClassPupils()">
                                            <c:forEach var="cls" items="${oracleClasses}">
                                                <option value="${cls}" ${cls == initialClass ? 'selected' : ''}>${cls}</option>
                                            </c:forEach>
                                        </select>
                                        <div style="display: flex; gap: 6px; flex-wrap: wrap;">
                                            <span class="nb-badge badge-success" id="topIncludePill">INCLUDE: 0 PUPILS</span>
                                            <span class="nb-badge badge-amber" id="topExcludePill">EXCLUDE: 0 PUPILS</span>
                                        </div>
                                    </div>
                                </div>

                                <!-- Date -->
                                <div class="step2-meta-box">
                                    <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: flex; align-items: center; gap: 5px; margin-bottom: 6px;">
                                        <%= IconUtil.icon("Calendar", "icon-xs") %>
                                        <span>DATE</span>
                                    </label>
                                    <input type="date" name="batchProgressDate" id="batchProgressDate" class="nb-input" value="<%= todayDate %>" required>
                                </div>

                                <!-- Assessor -->
                                <div class="step2-meta-box">
                                    <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase; display: flex; align-items: center; gap: 5px; margin-bottom: 6px;">
                                        <%= IconUtil.icon("UserCheck", "icon-xs") %>
                                        <span>ASSESSOR</span>
                                    </label>
                                    <input type="text" class="nb-input" value="<%= formAssessorVal %>" readonly style="background: #F8FAFC; cursor: not-allowed;">
                                </div>
                            </div>
                        </div>

                        <!-- Bottom Card: Include vs Exclude Boxes -->
                        <div class="nb-card">
                            <div class="inc-exc-2col">
                                <!-- INCLUDE BOX -->
                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: flex-start; gap: 8px;">
                                        <div>
                                            <h3 style="font-size: 0.92rem; font-weight: 900;">Include:</h3>
                                            <p style="font-size: 0.72rem; color: #64748B; font-weight: 600;">
                                                Pupils below receive uniform class progress. Click <strong>&times;</strong> to move to Exclude.
                                            </p>
                                        </div>
                                        <span class="nb-badge badge-success" id="includeCountBadge">0 PUPILS</span>
                                    </div>
                                    <div class="dashed-bucket" id="includePupilsList"></div>
                                </div>

                                <!-- EXCLUDE BOX -->
                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: flex-start; gap: 8px;">
                                        <div>
                                            <h3 style="font-size: 0.92rem; font-weight: 900;">Exclude:</h3>
                                            <p style="font-size: 0.72rem; color: #64748B; font-weight: 600;">
                                                Pupils below will be rated individually in Step 4. Click <strong>&times;</strong> to return to Include.
                                            </p>
                                        </div>
                                        <span class="nb-badge badge-warning" id="excludeCountBadge">0 PUPILS</span>
                                    </div>
                                    <div class="dashed-bucket exclude-dashed" id="excludePupilsList"></div>
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- STEP 3: UNIFORM PROGRESS RATING FOR INCLUDED PUPILS -->
                    <div class="nb-card step-panel" id="batchPanel3">
                        <div style="display: flex; justify-content: space-between; align-items: flex-start; flex-wrap: wrap; gap: 10px;">
                            <div>
                                <span class="nb-badge badge-purple">STEP 3</span>
                                <h2 style="font-size: 1.15rem; font-weight: 900; margin-top: 8px;">Uniform Progress Rating for Included Pupils</h2>
                                <p style="font-size: 0.78rem; color: #64748B; font-weight: 600; margin-top: 2px;">
                                    Set the uniform rating scale (1-5) and comment for all pupils in the Include box.
                                </p>
                            </div>
                            <span class="nb-badge badge-success" id="step3IncludeSummary">0 Included Pupils</span>
                        </div>

                        <div class="uniform-pupils-banner">
                            Pupils receiving uniform rating: <strong id="uniformPupilNamesList">-</strong>
                        </div>

                        <div id="step3EmptyNotice" style="display: none; margin-top: 14px; background: #FFFBEB; border: 2px solid #F59E0B; border-radius: 14px; padding: 12px 16px; font-size: 0.78rem; font-weight: 700; color: #92400E;">
                            All pupils in this class have been moved to Exclude. Please proceed to <strong>Step 4</strong> to rate the excluded pupils.
                        </div>

                        <div id="step3RatingBody">
                            <div class="demo-3col-grid">
                                <!-- READING -->
                                <div class="demo-domain-box">
                                    <div style="display: flex; justify-content: space-between; align-items: center;">
                                        <span class="nb-badge badge-yellow">
                                            <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                            <span>READING</span>
                                        </span>
                                        <span class="nb-badge" style="background:#F8FAFC;" id="incReadingScaleLbl">Skala 4/5</span>
                                    </div>
                                    <div style="font-size: 0.75rem; font-weight: 700; color: #475569;" id="incReadingTopicPreview"></div>
                                    <input type="hidden" name="incReadingRating" id="inc_reading_scale" value="4">
                                    <div class="demo-5scale-row">
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('reading', 1, this)">1</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('reading', 2, this)">2</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('reading', 3, this)">3</div>
                                        <div class="demo-scale-box selected" onclick="selectBatchIncScale('reading', 4, this)">4</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('reading', 5, this)">5</div>
                                    </div>
                                    <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase;">UNIFORM TEACHER COMMENT (READING)</label>
                                    <textarea name="incReadingComment" class="nb-textarea" rows="3" placeholder="Write shared comment for Reading..."></textarea>
                                </div>

                                <!-- WRITING -->
                                <div class="demo-domain-box">
                                    <div style="display: flex; justify-content: space-between; align-items: center;">
                                        <span class="nb-badge badge-coral">
                                            <%= IconUtil.icon("PenTool", "icon-xs") %>
                                            <span>WRITING</span>
                                        </span>
                                        <span class="nb-badge" style="background:#F8FAFC;" id="incWritingScaleLbl">Skala 4/5</span>
                                    </div>
                                    <div style="font-size: 0.75rem; font-weight: 700; color: #475569;" id="incWritingTopicPreview"></div>
                                    <input type="hidden" name="incWritingRating" id="inc_writing_scale" value="4">
                                    <div class="demo-5scale-row">
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('writing', 1, this)">1</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('writing', 2, this)">2</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('writing', 3, this)">3</div>
                                        <div class="demo-scale-box selected" onclick="selectBatchIncScale('writing', 4, this)">4</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('writing', 5, this)">5</div>
                                    </div>
                                    <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase;">UNIFORM TEACHER COMMENT (WRITING)</label>
                                    <textarea name="incWritingComment" class="nb-textarea" rows="3" placeholder="Write shared comment for Writing..."></textarea>
                                </div>

                                <!-- COUNTING -->
                                <div class="demo-domain-box">
                                    <div style="display: flex; justify-content: space-between; align-items: center;">
                                        <span class="nb-badge badge-mint">
                                            <%= IconUtil.icon("Hash", "icon-xs") %>
                                            <span>COUNTING</span>
                                        </span>
                                        <span class="nb-badge" style="background:#F8FAFC;" id="incCountingScaleLbl">Skala 4/5</span>
                                    </div>
                                    <div style="font-size: 0.75rem; font-weight: 700; color: #475569;" id="incCountingTopicPreview"></div>
                                    <input type="hidden" name="incCountingRating" id="inc_counting_scale" value="4">
                                    <div class="demo-5scale-row">
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('counting', 1, this)">1</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('counting', 2, this)">2</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('counting', 3, this)">3</div>
                                        <div class="demo-scale-box selected" onclick="selectBatchIncScale('counting', 4, this)">4</div>
                                        <div class="demo-scale-box" onclick="selectBatchIncScale('counting', 5, this)">5</div>
                                    </div>
                                    <label style="font-size: 0.65rem; font-weight: 900; color: #64748B; text-transform: uppercase;">UNIFORM TEACHER COMMENT (COUNTING)</label>
                                    <textarea name="incCountingComment" class="nb-textarea" rows="3" placeholder="Write shared comment for Counting..."></textarea>
                                </div>
                            </div>

                            <!-- HOME ACTIVITY RECOMMENDATION -->
                            <div class="home-rec-panel">
                                <label style="font-size: 0.78rem; font-weight: 900; display: flex; align-items: center; gap: 6px; margin-bottom: 8px;">
                                    <%= IconUtil.icon("Home", "icon-xs") %>
                                    <span>Home Activity Recommendation (Optional - For Parents)</span>
                                </label>
                                <textarea name="incHomeRecommendation" class="nb-textarea" rows="2" placeholder="Example: Parents are encouraged to spend 10 minutes reading picture books together at home..."></textarea>
                            </div>
                        </div>
                    </div>

                    <!-- STEP 4: EXCLUDED PUPILS ASSESSMENT (DYNAMIC SECTIONS) -->
                    <div class="step-panel" id="batchPanel4">
                        <div class="nb-card" id="noExcludedCard" style="display: none;">
                            <div style="display: flex; align-items: center; gap: 12px;">
                                <div style="width: 40px; height: 40px; border-radius: 12px; background: #D1FAE5; border: 2px solid var(--border-dark); display: flex; align-items: center; justify-content: center; color: #065F46; font-weight: 900;">
                                    &#10003;
                                </div>
                                <div>
                                    <h3 style="font-size: 1rem; font-weight: 900;">No Excluded Pupils</h3>
                                    <p style="font-size: 0.76rem; color: #475569; font-weight: 600;">
                                        All pupils in this class will receive the uniform rating from <strong>Step 3</strong>. Click Save below to record all assessments.
                                    </p>
                                </div>
                            </div>
                        </div>

                        <div class="excluded-sections-stack" id="excludedSectionsContainer"></div>
                    </div>

                    <!-- BOTTOM NAVIGATION & SUBMIT BAR (BATCH) -->
                    <div class="nb-card" style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px;">
                        <div style="font-size: 0.78rem; font-weight: 700; color: #475569; display: flex; align-items: center; gap: 8px;">
                            <span id="batchBottomIcon" style="color: var(--purple-accent); display: inline-flex; align-items: center;">
                                <%= IconUtil.icon("Info", "icon-sm") %>
                            </span>
                            <span id="batchBottomStatusText">Class Kindergarten 3B: 0 Included (Uniform) + 0 Excluded (Individual).</span>
                        </div>

                        <div style="display: flex; gap: 10px; align-items: center; flex-wrap: wrap;">
                            <button type="button" class="nb-btn" id="btnBatchPrev" onclick="prevBatchStep()" style="display: none;">
                                <%= IconUtil.icon("ArrowLeft", "icon-xs") %>
                                <span>Previous</span>
                            </button>

                            <a href="${pageContext.request.contextPath}/ProgressServlet?studentId=${initialStudentId}" class="nb-btn" id="btnBatchCancel">
                                Cancel
                            </a>

                            <button type="button" class="nb-btn nb-btn-yellow" id="btnBatchNext" onclick="nextBatchStep()" style="padding: 10px 22px;">
                                <span id="btnBatchNextLabel">Next: Class &amp; Pupils</span>
                                <%= IconUtil.icon("ArrowRight", "icon-xs") %>
                            </button>

                            <button type="submit" class="nb-btn nb-btn-mint" id="btnBatchSubmit" style="display: none; padding: 10px 22px;">
                                <%= IconUtil.icon("Save", "icon-xs") %>
                                <span id="btnBatchSubmitLabel">Save All Class Records (0 Pupils)</span>
                            </button>
                        </div>
                    </div>
                </form>
                <% } %>

                <!-- ======================================================================
                     MOD B: INDIVIDUAL PUPIL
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
                                            CLASS SELECTION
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
                                            TARGET PUPIL
                                        </label>
                                        <select id="studentSelect" class="nb-select" onchange="updateStudentContext(this)">
                                            <c:forEach var="st" items="${oracleStudents}">
                                                <c:set var="stClass" value="${studentClassMap[st.studentID]}" />
                                                <option value="${st.studentID}"
                                                        data-class="${stClass}"
                                                        data-age="${st.studentAge}"
                                                        data-parent="${parentNameMap[st.studentID]}"
                                                        ${st.studentID == initialStudentId ? 'selected' : ''}>
                                                    ${st.studentName} — ${stClass} (${st.studentAge} Years)
                                                </option>
                                            </c:forEach>
                                        </select>
                                    </div>

                                    <div style="display: flex; gap: 8px; align-items: center; flex-wrap: wrap;">
                                        <span class="nb-badge badge-target">
                                            <%= IconUtil.icon("Target", "icon-xs") %>
                                            <span id="lblTargetAge">SASARAN UMUR ${initialAge} TAHUN: SKALA 4: MAHIR (PROFICIENT)</span>
                                        </span>
                                        <span style="font-size: 0.72rem; font-weight: 600; color: #475569;">
                                            Parent: <strong id="lblParent" style="color: var(--border-dark);">${initialParent}</strong>
                                        </span>
                                    </div>
                                </div>
                            </div>

                            <div style="background: #FFF; border: 2px solid var(--border-dark); border-radius: 18px; padding: 14px 16px; box-shadow: var(--shadow-sm);">
                                <label style="font-size: 0.65rem; font-weight: 900; text-transform: uppercase; color: #64748B; display: flex; align-items: center; gap: 5px; margin-bottom: 6px;">
                                    <%= IconUtil.icon("Calendar", "icon-xs") %>
                                    <span>ASSESSMENT DATE</span>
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
                                    <span>ASSESSOR</span>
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
                                        Pratonton Kad Rekod 3 Teras &amp; Radar Chart (Live Preview)
                                        <span style="width: 8px; height: 8px; background: #10B981; border-radius: 50%; display: inline-block;"></span>
                                    </h3>
                                    <p style="font-size: 0.7rem; color: #64748B; font-weight: 600;">
                                        Peringatan: Umur <strong id="lblPreviewAge">${initialAge} tahun</strong> disasarkan mencapai <strong>Skala 4: Mahir (Proficient)</strong>.
                                    </p>
                                </div>
                            </div>
                            <span class="nb-badge" style="background: #FFF; border: 2px solid var(--border-dark);">RADAR &amp; ALERT SYNC</span>
                        </div>

                        <div class="preview-grid">
                            <div class="preview-card" id="prevCard1" onclick="goToStep(1)">
                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;">
                                        <span class="nb-badge badge-yellow"><%= IconUtil.icon("BookOpen", "icon-xs") %><span>READING</span></span>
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
                                        <span class="nb-badge badge-coral"><%= IconUtil.icon("PenTool", "icon-xs") %><span>WRITING</span></span>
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
                                        <span class="nb-badge badge-mint"><%= IconUtil.icon("Hash", "icon-xs") %><span>COUNTING</span></span>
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
                            <div><div class="step-pill-title">Reading</div><div class="step-pill-sub">Langkah 1: Kemahiran Membaca</div></div>
                        </button>
                        <button type="button" class="step-pill-btn locked" id="stepTab2" onclick="goToStep(2)">
                            <span class="step-num-circle" id="stepCircle2">2</span>
                            <div><div class="step-pill-title">Writing</div><div class="step-pill-sub">Langkah 2: Kemahiran Menulis</div></div>
                        </button>
                        <button type="button" class="step-pill-btn locked" id="stepTab3" onclick="goToStep(3)">
                            <span class="step-num-circle" id="stepCircle3">3</span>
                            <div><div class="step-pill-title">Counting</div><div class="step-pill-sub">Langkah 3: Kemahiran Mengira</div></div>
                        </button>
                        <button type="button" class="step-pill-btn locked" id="stepTab4" onclick="goToStep(4)">
                            <span class="step-num-circle" id="stepCircle4">4</span>
                            <div><div class="step-pill-title">Cadangan</div><div class="step-pill-sub">Langkah 4: Aktiviti di Rumah</div></div>
                        </button>
                    </div>

                    <!-- LANGKAH 1: READING -->
                    <div class="nb-card step-panel active" id="stepPanel1">
                        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 14px;">
                            <div style="width: 38px; height: 38px; background: var(--yellow-accent); border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center;">
                                <%= IconUtil.icon("BookOpen", "icon-sm") %>
                            </div>
                            <div>
                                <div style="display: flex; gap: 6px; align-items: center;">
                                    <span class="nb-badge badge-yellow">TERAS 1</span>
                                    <h2 style="font-size: 1.05rem; font-weight: 900;">Reading (Fonik &amp; Kemahiran Membaca)</h2>
                                </div>
                                <p style="font-size: 0.7rem; color: #64748B;">Pentaksiran penguasaan vokal, konsonan, suku kata terbuka (KV) &amp; pemahaman teks bacaan.</p>
                            </div>
                        </div>

                        <label style="font-size: 0.75rem; font-weight: 900; display: block; margin-bottom: 4px;">Tajuk / Topik Pentaksiran Reading <span style="color:red;">*</span></label>
                        <input type="text" name="readingTopic" id="readingTopic" class="nb-input" value="<%= readTopicVal %>" oninput="updateLivePreview()" required>

                        <div class="scale-selector-container">
                            <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
                                <div>
                                    <label style="font-size: 0.75rem; font-weight: 900; display: flex; align-items: center; gap: 5px;">
                                        <%= IconUtil.icon("Award", "icon-xs") %>
                                        <span>Skala Penilaian Perkembangan (Rating Scale 1 - 5)</span>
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
                                <span id="readingBenchmarkText"><%= readScaleVal >= 4 ? "Mencapai Penanda Aras Umur (Skala 4: Mahir (Proficient))" : "AMARAN JURANG PERKEMBANGAN" %></span>
                                <span class="nb-badge <%= readScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="readingBenchmarkBadge"><%= readScaleVal >= 4 ? "Sasaran Tercapai" : "Jurang -" + (4 - readScaleVal) + " Skala" %></span>
                            </div>
                        </div>

                        <div style="margin-top: 16px;">
                            <label style="font-size: 0.78rem; font-weight: 900; display: flex; align-items: center; gap: 6px; margin-bottom: 6px;">
                                <%= IconUtil.icon("MessageSquare", "icon-xs") %>
                                <span>Komen &amp; Pemerhatian Guru (Reading)</span>
                            </label>
                            <textarea name="readingComment" class="nb-textarea" rows="4" placeholder="Tulis komen atau pemerhatian guru..."><%= readNotesVal %></textarea>
                        </div>
                    </div>

                    <!-- LANGKAH 2: WRITING -->
                    <div class="nb-card step-panel" id="stepPanel2">
                        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 14px;">
                            <div style="width: 38px; height: 38px; background: var(--coral-accent); color:#FFF; border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center;">
                                <%= IconUtil.icon("PenTool", "icon-sm") %>
                            </div>
                            <div>
                                <div style="display: flex; gap: 6px; align-items: center;">
                                    <span class="nb-badge badge-coral">TERAS 2</span>
                                    <h2 style="font-size: 1.05rem; font-weight: 900;">Writing (Motor Halus &amp; Kemahiran Menulis)</h2>
                                </div>
                                <p style="font-size: 0.7rem; color: #64748B;">Pentaksiran genggaman pensel tripod, kawalan koordinasi tangan-mata, dan pembentukan huruf.</p>
                            </div>
                        </div>

                        <label style="font-size: 0.75rem; font-weight: 900; display: block; margin-bottom: 4px;">Tajuk / Topik Pentaksiran Writing <span style="color:red;">*</span></label>
                        <input type="text" name="writingTopic" id="writingTopic" class="nb-input" value="<%= writeTopicVal %>" oninput="updateLivePreview()" required>

                        <div class="scale-selector-container">
                            <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
                                <div>
                                    <label style="font-size: 0.75rem; font-weight: 900; display: flex; align-items: center; gap: 5px;">
                                        <%= IconUtil.icon("Award", "icon-xs") %>
                                        <span>Skala Penilaian Perkembangan (Rating Scale 1 - 5)</span>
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
                                <span id="writingBenchmarkText"><%= writeScaleVal >= 4 ? "Mencapai Penanda Aras Umur (Skala 4: Mahir (Proficient))" : "AMARAN JURANG PERKEMBANGAN" %></span>
                                <span class="nb-badge <%= writeScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="writingBenchmarkBadge"><%= writeScaleVal >= 4 ? "Sasaran Tercapai" : "Jurang -" + (4 - writeScaleVal) + " Skala" %></span>
                            </div>
                        </div>

                        <div style="margin-top: 16px;">
                            <label style="font-size: 0.78rem; font-weight: 900; display: flex; align-items: center; gap: 6px; margin-bottom: 6px;">
                                <%= IconUtil.icon("MessageSquare", "icon-xs") %>
                                <span>Komen &amp; Pemerhatian Guru (Writing)</span>
                            </label>
                            <textarea name="writingComment" class="nb-textarea" rows="4" placeholder="Tulis komen atau pemerhatian guru..."><%= writeNotesVal %></textarea>
                        </div>
                    </div>

                    <!-- LANGKAH 3: COUNTING -->
                    <div class="nb-card step-panel" id="stepPanel3">
                        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 14px;">
                            <div style="width: 38px; height: 38px; background: var(--mint-accent); border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center;">
                                <%= IconUtil.icon("Hash", "icon-sm") %>
                            </div>
                            <div>
                                <div style="display: flex; gap: 6px; align-items: center;">
                                    <span class="nb-badge badge-mint">TERAS 3</span>
                                    <h2 style="font-size: 1.05rem; font-weight: 900;">Counting (Nombor, Operasi &amp; Bentuk Geometri)</h2>
                                </div>
                                <p style="font-size: 0.7rem; color: #64748B;">Pentaksiran pembilangan objek 1-ke-1, pengecaman angka, bentuk 2D dan operasi matematik awal.</p>
                            </div>
                        </div>

                        <label style="font-size: 0.75rem; font-weight: 900; display: block; margin-bottom: 4px;">Tajuk / Topik Pentaksiran Counting <span style="color:red;">*</span></label>
                        <input type="text" name="countingTopic" id="countingTopic" class="nb-input" value="<%= countTopicVal %>" oninput="updateLivePreview()" required>

                        <div class="scale-selector-container">
                            <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
                                <div>
                                    <label style="font-size: 0.75rem; font-weight: 900; display: flex; align-items: center; gap: 5px;">
                                        <%= IconUtil.icon("Award", "icon-xs") %>
                                        <span>Skala Penilaian Perkembangan (Rating Scale 1 - 5)</span>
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
                                <span id="countingBenchmarkText"><%= countScaleVal >= 4 ? "Mencapai Penanda Aras Umur (Skala 4: Mahir (Proficient))" : "AMARAN JURANG PERKEMBANGAN" %></span>
                                <span class="nb-badge <%= countScaleVal >= 4 ? "badge-success" : "badge-warning" %>" id="countingBenchmarkBadge"><%= countScaleVal >= 4 ? "Sasaran Tercapai" : "Jurang -" + (4 - countScaleVal) + " Skala" %></span>
                            </div>
                        </div>

                        <div style="margin-top: 16px;">
                            <label style="font-size: 0.78rem; font-weight: 900; display: flex; align-items: center; gap: 6px; margin-bottom: 6px;">
                                <%= IconUtil.icon("MessageSquare", "icon-xs") %>
                                <span>Komen &amp; Pemerhatian Guru (Counting)</span>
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

                    <!-- BOTTOM BAR (INDIVIDUAL) -->
                    <div class="nb-card" style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px;">
                        <div style="font-size: 0.75rem; font-weight: 700; color: #475569; display: flex; align-items: center; gap: 8px; max-width: 560px;">
                            <span id="bottomStatusIcon" style="color: var(--purple-accent); display: inline-flex; align-items: center;">
                                <%= IconUtil.icon("Info", "icon-sm") %>
                            </span>
                            <span id="bottomStatusText">Semua skor mencapai penanda aras umur (Skala 4: Mahir (Proficient)).</span>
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
                                <span id="btnNextLabel">Seterusnya: Writing</span>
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
    const statusTextMap = { 1: "NOT STARTED", 2: "EMERGING", 3: "DEVELOPING", 4: "PROFICIENT", 5: "MASTERED" };
    const stepNextNames = { 1: "Seterusnya: Writing", 2: "Seterusnya: Counting", 3: "Seterusnya: Cadangan" };

    const allStudentsData = [
        <%
            for (int i = 0; i < oracleStudents.size(); i++) {
                Student st = oracleStudents.get(i);
                int sid = st.getStudentID();
                String sName = escJs(st.getStudentName());
                String sCls = escJs(studentClassMap.getOrDefault(sid, "Kindergarten 3B"));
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

    // State bagi Whole Class Batch
    let batchCurrentStep = 1;
    let batchIncludedIds = [];
    let batchExcludedSections = [];
    let nextSectionUid = 1;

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
            loadBatchClassPupils();
            goToBatchStep(1);
        }
    });

    /* ========================================================================
       MODE SWITCHER (WHOLE CLASS BATCH vs INDIVIDUAL PUPIL)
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
            if (subEl) subEl.innerHTML = "Step 1: 3-Domain Topics &rarr; Step 2: Class &amp; Include/Exclude &rarr; Step 3: Rate Included &rarr; Step 4: Rate Excluded Pupils.";
        } else {
            if (batchForm) batchForm.style.display = "none";
            if (indForm) indForm.style.display = "flex";
            if (btnBatch) btnBatch.classList.remove("active");
            if (btnInd) btnInd.classList.add("active");
            if (subEl) subEl.innerText = "Assess a single selected pupil individually.";
        }
    }

    /* ========================================================================
       WHOLE CLASS BATCH LOGIC
       ======================================================================== */
    function setBatchTopic(inputId, textVal) {
        const el = document.getElementById(inputId);
        if (el) {
            el.value = textVal;
            syncBatchTopicPreviews();
        }
    }

    function syncBatchTopicPreviews() {
        const rTopic = document.getElementById("batchReadingTopic").value || "Pentaksiran Reading";
        const wTopic = document.getElementById("batchWritingTopic").value || "Pentaksiran Writing";
        const cTopic = document.getElementById("batchCountingTopic").value || "Pentaksiran Counting";

        const rEl = document.getElementById("incReadingTopicPreview");
        const wEl = document.getElementById("incWritingTopicPreview");
        const cEl = document.getElementById("incCountingTopicPreview");
        if (rEl) rEl.innerText = "Topik: " + rTopic;
        if (wEl) wEl.innerText = "Topik: " + wTopic;
        if (cEl) cEl.innerText = "Topik: " + cTopic;
    }

    function loadBatchClassPupils() {
        const clsSelect = document.getElementById("batchClassSelect");
        if (!clsSelect) return;
        const selectedCls = clsSelect.value;

        const classPupils = allStudentsData.filter(s => s.studentClass === selectedCls);
        batchIncludedIds = classPupils.map(s => s.id);
        batchExcludedSections = [];
        nextSectionUid = 1;

        renderIncludeExcludeLists();
        renderExcludedSections();
    }

    function getStudentById(id) {
        return allStudentsData.find(s => s.id === String(id));
    }

    function getAllExcludedIds() {
        const ids = [];
        batchExcludedSections.forEach(sec => {
            sec.studentIds.forEach(id => ids.push(id));
        });
        return ids;
    }

    function excludePupilFromInclude(studentId) {
        studentId = String(studentId);
        batchIncludedIds = batchIncludedIds.filter(id => id !== studentId);

        if (batchExcludedSections.length === 0) {
            const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
            const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
            const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);
            batchExcludedSections.push({
                uid: nextSectionUid++,
                studentIds: [studentId],
                reading: incR,
                writing: incW,
                counting: incC,
                readComment: "Skala Penilaian: " + incR + "/5 (" + capitalizeTitle(statusTextMap[incR]) + "). Sasaran umur tercapai.",
                writeComment: "Skala Penilaian: " + incW + "/5 (" + capitalizeTitle(statusTextMap[incW]) + "). Sasaran umur tercapai.",
                countComment: "Skala Penilaian: " + incC + "/5 (" + capitalizeTitle(statusTextMap[incC]) + "). Sasaran umur tercapai.",
                homeRec: ""
            });
        } else {
            if (!batchExcludedSections[0].studentIds.includes(studentId)) {
                batchExcludedSections[0].studentIds.push(studentId);
            }
        }

        renderIncludeExcludeLists();
        renderExcludedSections();
    }

    function restorePupilToInclude(studentId) {
        studentId = String(studentId);
        batchExcludedSections.forEach(sec => {
            sec.studentIds = sec.studentIds.filter(id => id !== studentId);
        });
        batchExcludedSections = batchExcludedSections.filter(sec => sec.studentIds.length > 0);

        if (!batchIncludedIds.includes(studentId)) {
            batchIncludedIds.push(studentId);
        }

        renderIncludeExcludeLists();
        renderExcludedSections();
    }

    function splitPupilToNewSection(fromSectionIndex, studentId) {
        studentId = String(studentId);
        const sourceSec = batchExcludedSections[fromSectionIndex];
        if (!sourceSec || sourceSec.studentIds.length <= 1) return;

        sourceSec.studentIds = sourceSec.studentIds.filter(id => id !== studentId);

        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);

        batchExcludedSections.push({
            uid: nextSectionUid++,
            studentIds: [studentId],
            reading: incR,
            writing: incW,
            counting: incC,
            readComment: "Skala Penilaian: " + incR + "/5 (" + capitalizeTitle(statusTextMap[incR]) + "). Sasaran umur tercapai.",
            writeComment: "Skala Penilaian: " + incW + "/5 (" + capitalizeTitle(statusTextMap[incW]) + "). Sasaran umur tercapai.",
            countComment: "Skala Penilaian: " + incC + "/5 (" + capitalizeTitle(statusTextMap[incC]) + "). Sasaran umur tercapai.",
            homeRec: ""
        });

        renderExcludedSections();
    }

    function returnPupilToPrimarySection(fromSectionIndex, studentId) {
        studentId = String(studentId);
        if (fromSectionIndex === 0) return;

        const sourceSec = batchExcludedSections[fromSectionIndex];
        if (!sourceSec) return;

        sourceSec.studentIds = sourceSec.studentIds.filter(id => id !== studentId);
        if (!batchExcludedSections[0].studentIds.includes(studentId)) {
            batchExcludedSections[0].studentIds.push(studentId);
        }

        batchExcludedSections = batchExcludedSections.filter(sec => sec.studentIds.length > 0);
        renderExcludedSections();
    }

    function renderIncludeExcludeLists() {
        const incContainer = document.getElementById("includePupilsList");
        const excContainer = document.getElementById("excludePupilsList");
        const incBadge = document.getElementById("includeCountBadge");
        const excBadge = document.getElementById("excludeCountBadge");
        const topIncPill = document.getElementById("topIncludePill");
        const topExcPill = document.getElementById("topExcludePill");

        const excludedIds = getAllExcludedIds();

        if (incBadge) incBadge.innerText = batchIncludedIds.length + " PUPILS";
        if (excBadge) excBadge.innerText = excludedIds.length + " PUPILS";
        if (topIncPill) topIncPill.innerText = "INCLUDE: " + batchIncludedIds.length + " PUPILS";
        if (topExcPill) topExcPill.innerText = "EXCLUDE: " + excludedIds.length + " PUPILS";

        if (incContainer) {
            if (batchIncludedIds.length === 0) {
                incContainer.innerHTML = '<span style="font-size:0.75rem; color:#64748B; font-weight:600; margin:auto;">No pupils in Include list.</span>';
            } else {
                incContainer.innerHTML = batchIncludedIds.map(id => {
                    const st = getStudentById(id);
                    if (!st) return "";
                    return '<div class="pupil-pill-inc">' +
                        '<span>' + escapeHtml(st.name) + '</span>' +
                        '<button type="button" class="pill-x-btn" title="Move to Exclude" onclick="excludePupilFromInclude(\'' + st.id + '\')">&times;</button>' +
                    '</div>';
                }).join("");
            }
        }

        if (excContainer) {
            if (excludedIds.length === 0) {
                excContainer.innerHTML = '<span style="font-size:0.75rem; color:#94A3B8; font-weight:600; margin:auto; text-align:center;">No excluded pupils. Click &times; next to a pupil name in the Include box to rate them individually.</span>';
            } else {
                excContainer.innerHTML = excludedIds.map(id => {
                    const st = getStudentById(id);
                    if (!st) return "";
                    return '<div class="pupil-pill-exc">' +
                        '<span>' + escapeHtml(st.name) + '</span>' +
                        '<button type="button" class="pill-x-btn" title="Return to Include" onclick="restorePupilToInclude(\'' + st.id + '\')">&times;</button>' +
                    '</div>';
                }).join("");
            }
        }

        const step3Sum = document.getElementById("step3IncludeSummary");
        const step3Empty = document.getElementById("step3EmptyNotice");
        const step3Body = document.getElementById("step3RatingBody");
        const namesBanner = document.getElementById("uniformPupilNamesList");

        if (step3Sum) step3Sum.innerText = batchIncludedIds.length + " Included Pupils";
        if (namesBanner) {
            const names = batchIncludedIds.map(id => {
                const st = getStudentById(id);
                return st ? st.name : "";
            }).filter(Boolean);
            namesBanner.innerText = names.length > 0 ? names.join(", ") : "-";
        }

        if (step3Empty && step3Body) {
            if (batchIncludedIds.length === 0) {
                step3Empty.style.display = "block";
                step3Body.style.display = "none";
            } else {
                step3Empty.style.display = "none";
                step3Body.style.display = "block";
            }
        }

        const wiz2 = document.getElementById("wizStep2Sub");
        const wiz3 = document.getElementById("wizStep3Sub");
        const wiz4 = document.getElementById("wizStep4Sub");
        const clsName = document.getElementById("batchClassSelect") ? document.getElementById("batchClassSelect").value : "";

        if (wiz2) wiz2.innerText = clsName + " • " + batchIncludedIds.length + " Include • " + excludedIds.length + " Exclude";
        if (wiz3) wiz3.innerText = "Rate " + batchIncludedIds.length + " included pupil(s)";
        if (wiz4) wiz4.innerText = excludedIds.length + " pupils excluded";

        updateBatchBottomBar();
    }

    function selectBatchIncScale(domain, val, btnElem) {
        document.getElementById("inc_" + domain + "_scale").value = val;
        const cap = capitalize(domain);
        const lbl = document.getElementById("inc" + cap + "ScaleLbl");
        if (lbl) lbl.innerText = "Skala " + val + "/5";

        const parent = btnElem.closest(".demo-5scale-row");
        parent.querySelectorAll(".demo-scale-box").forEach(b => b.classList.remove("selected"));
        btnElem.classList.add("selected");

        renderExcludedSections();
    }

    function setSectionScale(secIndex, domain, val) {
        const sec = batchExcludedSections[secIndex];
        if (!sec) return;
        sec[domain] = val;
        renderExcludedSections();
    }

    function updateSectionText(secIndex, field, val) {
        const sec = batchExcludedSections[secIndex];
        if (!sec) return;
        sec[field] = val;
    }

    function isSectionConflictWithInclude(sec) {
        if (batchIncludedIds.length === 0) return false;
        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);
        return (sec.reading === incR && sec.writing === incW && sec.counting === incC);
    }

    function getTargetBadgeHtml(scale) {
        if (scale >= 5) {
            return '<span class="nb-badge badge-success">EXCEEDS TARGET</span>';
        } else if (scale === 4) {
            return '<span class="nb-badge badge-success">MEETS TARGET</span>';
        } else {
            return '<span class="nb-badge badge-amber">BELOW TARGET</span>';
        }
    }

    function renderExcludedSections() {
        const container = document.getElementById("excludedSectionsContainer");
        const noExcCard = document.getElementById("noExcludedCard");
        if (!container) return;

        if (batchExcludedSections.length === 0) {
            container.innerHTML = "";
            if (noExcCard) noExcCard.style.display = "block";
            updateBatchBottomBar();
            return;
        }

        if (noExcCard) noExcCard.style.display = "none";

        const incR = parseInt(document.getElementById("inc_reading_scale").value || "4", 10);
        const incW = parseInt(document.getElementById("inc_writing_scale").value || "4", 10);
        const incC = parseInt(document.getElementById("inc_counting_scale").value || "4", 10);

        const rTopic = escapeHtml(document.getElementById("batchReadingTopic").value || "Pentaksiran Reading");
        const wTopic = escapeHtml(document.getElementById("batchWritingTopic").value || "Pentaksiran Writing");
        const cTopic = escapeHtml(document.getElementById("batchCountingTopic").value || "Pentaksiran Counting");

        container.innerHTML = batchExcludedSections.map((sec, idx) => {
            const secNumber = idx + 1;
            const hasConflict = isSectionConflictWithInclude(sec);

            const pillsHtml = sec.studentIds.map(id => {
                const st = getStudentById(id);
                if (!st) return "";
                const xBtn = (idx === 0)
                    ? (sec.studentIds.length > 1
                        ? '<button type="button" class="pill-x-btn" title="Split into new Step 4 section" onclick="splitPupilToNewSection(0, \'' + st.id + '\')">&times;</button>'
                        : '')
                    : '<button type="button" class="pill-x-btn" title="Return pupil to Section 1" onclick="returnPupilToPrimarySection(' + idx + ', \'' + st.id + '\')">&times;</button>';

                return '<div class="pupil-pill-exc">' +
                    '<span>' + escapeHtml(st.name) + '</span>' +
                    xBtn +
                '</div>';
            }).join("");

            const rightHint = (idx === 0)
                ? (sec.studentIds.length > 1
                    ? 'Click <strong>&times;</strong> on a pupil name to split them into a new Step 4 section below'
                    : 'At least 1 pupil remains in Section 1')
                : 'Click <strong>&times;</strong> to return pupil to Section 1';

            const secTitle = (idx === 0)
                ? 'Excluded Pupils Assessment (Section 1)'
                : 'Excluded Pupils Assessment &mdash; Section ' + secNumber + ' (Different Rating)';

            const secSubtitle = (idx === 0)
                ? 'Ratings cannot match the Include group. If excluded pupils need different ratings, click &times; on a pupil name to open another Step 4 section below.'
                : 'Extra section for pupils with a different rating (must also differ from Include). Click &times; on a pupil name to return them to Section 1.';

            const conflictHtml = hasConflict
                ? '<div class="conflict-alert-box">' +
                  '<div style="font-weight:900; margin-bottom:2px;">&#9888; RATINGS CANNOT MATCH THE INCLUDE GROUP</div>' +
                  '<div>This section\'s ratings (Reading ' + sec.reading + '/5, Writing ' + sec.writing + '/5, Counting ' + sec.counting + '/5) match the Include group. Please change at least one domain rating.</div>' +
                  '</div>'
                : '';

            return '<div class="nb-card" style="' + (hasConflict ? 'border-color:#E11D48; box-shadow:4px 4px 0px 0px #E11D48;' : '') + '">' +
                '<div style="display:flex; justify-content:space-between; align-items:flex-start; flex-wrap:wrap; gap:8px;">' +
                    '<div>' +
                        '<div style="display:flex; gap:8px; align-items:center; flex-wrap:wrap;">' +
                            '<span class="nb-badge badge-warning">STEP 4 &bull; SECTION ' + secNumber + '</span>' +
                            '<span class="nb-badge badge-purple">INCLUDE RATING: R:' + incR + ' &bull; W:' + incW + ' &bull; C:' + incC + '</span>' +
                        '</div>' +
                        '<h2 style="font-size:1.15rem; font-weight:900; margin-top:8px;">' + secTitle + '</h2>' +
                        '<p style="font-size:0.78rem; color:#64748B; font-weight:600; margin-top:2px;">' + secSubtitle + '</p>' +
                    '</div>' +
                    '<span class="nb-badge badge-amber">' + sec.studentIds.length + ' Pupils</span>' +
                '</div>' +

                '<div class="sec-pupils-box">' +
                    '<div style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:6px; margin-bottom:10px;">' +
                        '<span style="font-size:0.78rem; font-weight:900; color:var(--border-dark);">Pupils in Section ' + secNumber + ':</span>' +
                        '<span style="font-size:0.7rem; font-weight:600; color:#64748B;">' + rightHint + '</span>' +
                    '</div>' +
                    '<div style="display:flex; flex-wrap:wrap; gap:10px;">' + pillsHtml + '</div>' +
                '</div>' +

                conflictHtml +

                '<div class="demo-3col-grid">' +
                    buildExcludedDomainHtml(idx, 'reading', 'READING', 'yellow', rTopic, sec.reading, sec.readComment, 'readComment') +
                    buildExcludedDomainHtml(idx, 'writing', 'WRITING', 'coral', wTopic, sec.writing, sec.writeComment, 'writeComment') +
                    buildExcludedDomainHtml(idx, 'counting', 'COUNTING', 'mint', cTopic, sec.counting, sec.countComment, 'countComment') +
                '</div>' +

                '<div class="home-rec-panel">' +
                    '<label style="font-size:0.78rem; font-weight:900; display:flex; align-items:center; gap:6px; margin-bottom:8px;">' +
                        '<span>Home Activity Recommendation &mdash; Section ' + secNumber + ' (Optional - For Parents)</span>' +
                    '</label>' +
                    '<textarea class="nb-textarea" rows="2" placeholder="Example: Parents are encouraged to spend 10 minutes reading picture books together at home..." oninput="updateSectionText(' + idx + ', \'homeRec\', this.value)">' + escapeHtml(sec.homeRec) + '</textarea>' +
                '</div>' +
            '</div>';
        }).join("");

        updateBatchBottomBar();
    }

    function buildExcludedDomainHtml(secIdx, domain, label, color, topicText, selectedVal, commentVal, commentField) {
        let buttonsHtml = "";
        for (let s = 1; s <= 5; s++) {
            const selCls = (selectedVal === s) ? " selected" : "";
            buttonsHtml += '<div class="demo-scale-box' + selCls + '" onclick="setSectionScale(' + secIdx + ', \'' + domain + '\', ' + s + ')">' + s + '</div>';
        }

        return '<div class="demo-domain-box">' +
            '<div style="display:flex; justify-content:space-between; align-items:center; gap:6px; flex-wrap:wrap;">' +
                '<span class="nb-badge badge-' + color + '">' + label + '</span>' +
                '<div style="display:flex; gap:5px; align-items:center;">' +
                    '<span class="nb-badge" style="background:#F8FAFC;">Skala ' + selectedVal + '/5</span>' +
                    getTargetBadgeHtml(selectedVal) +
                '</div>' +
            '</div>' +
            '<div style="font-size:0.75rem; font-weight:700; color:#475569;">Topik: ' + topicText + '</div>' +
            '<label style="font-size:0.65rem; font-weight:900; color:#64748B; text-transform:uppercase;">RATING (SCALE 1-5)</label>' +
            '<div class="demo-5scale-row">' + buttonsHtml + '</div>' +
            '<label style="font-size:0.65rem; font-weight:900; color:#64748B; text-transform:uppercase;">EXISTING / UPDATED COMMENT (' + label + ')</label>' +
            '<textarea class="nb-textarea" rows="3" oninput="updateSectionText(' + secIdx + ', \'' + commentField + '\', this.value)">' + escapeHtml(commentVal) + '</textarea>' +
        '</div>';
    }

    function hasAnyBatchConflict() {
        return batchExcludedSections.some(sec => isSectionConflictWithInclude(sec));
    }

    function goToBatchStep(stepNum) {
        batchCurrentStep = stepNum;
        syncBatchTopicPreviews();

        for (let i = 1; i <= 4; i++) {
            const panel = document.getElementById("batchPanel" + i);
            const tab = document.getElementById("bStepTab" + i);
            const circle = document.getElementById("bStepCircle" + i);

            if (panel) {
                panel.classList.toggle("active", i === stepNum);
                if (i === 2) panel.style.display = (i === stepNum) ? "flex" : "none";
            }
            if (tab) {
                tab.classList.remove("active", "completed");
                if (i === stepNum) {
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

        if (stepNum === 4) {
            renderExcludedSections();
        }

        updateBatchBottomBar();
    }

    function nextBatchStep() {
        if (batchCurrentStep < 4) {
            goToBatchStep(batchCurrentStep + 1);
            document.getElementById("batchWizardBar").scrollIntoView({ behavior: "smooth", block: "nearest" });
        }
    }

    function prevBatchStep() {
        if (batchCurrentStep > 1) {
            goToBatchStep(batchCurrentStep - 1);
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

        const excCount = getAllExcludedIds().length;
        const totalPupils = batchIncludedIds.length + excCount;
        const conflict = hasAnyBatchConflict();
        const clsName = document.getElementById("batchClassSelect") ? document.getElementById("batchClassSelect").value : "";

        if (statusTxt) {
            if (conflict && batchCurrentStep === 4) {
                statusTxt.innerHTML = '<strong style="color:#BE123C;">Cannot save:</strong> Excluded section rating cannot match the Include group.';
                if (statusIcon) statusIcon.style.color = "#E11D48";
            } else {
                statusTxt.innerHTML = 'Class <strong>' + escapeHtml(clsName) + '</strong>: <strong>' + batchIncludedIds.length + '</strong> Included (Uniform) + <strong>' + excCount + '</strong> Excluded (Individual).';
                if (statusIcon) statusIcon.style.color = "var(--purple-accent)";
            }
        }

        if (batchCurrentStep < 4) {
            if (btnNext) {
                btnNext.style.display = "inline-flex";
                const lbl = document.getElementById("btnBatchNextLabel");
                if (lbl) {
                    if (batchCurrentStep === 1) lbl.innerText = "Next: Class & Pupils";
                    else if (batchCurrentStep === 2) lbl.innerText = "Next: Uniform Progress";
                    else if (batchCurrentStep === 3) lbl.innerText = "Next: Rate Excluded (" + excCount + ")";
                }
            }
            if (btnSubmit) btnSubmit.style.display = "none";
        } else {
            if (btnNext) btnNext.style.display = "none";
            if (btnSubmit) {
                btnSubmit.style.display = "inline-flex";
                btnSubmit.disabled = conflict || totalPupils === 0;
                const lbl = document.getElementById("btnBatchSubmitLabel");
                if (lbl) lbl.innerText = "Save All Class Records (" + totalPupils + " Pupils)";
            }
        }
    }

    function prepareBatchSubmission() {
        const totalPupils = batchIncludedIds.length + getAllExcludedIds().length;
        if (totalPupils === 0) {
            alert("Tiada murid untuk disimpan bagi kelas ini.");
            return false;
        }
        if (hasAnyBatchConflict()) {
            alert("Ratings cannot match the Include group. Please change at least one domain rating.");
            return false;
        }

        const form = document.getElementById("batchProgressForm");
        form.querySelectorAll(".dynamic-sec-input").forEach(el => el.remove());

        document.getElementById("includedStudentIDsInput").value = batchIncludedIds.join(",");
        document.getElementById("excludedSectionCountInput").value = String(batchExcludedSections.length);

        batchExcludedSections.forEach((sec, idx) => {
            appendHiddenInput(form, "secStudentIDs_" + idx, sec.studentIds.join(","));
            appendHiddenInput(form, "secReadingRating_" + idx, String(sec.reading));
            appendHiddenInput(form, "secReadingComment_" + idx, sec.readComment || "");
            appendHiddenInput(form, "secWritingRating_" + idx, String(sec.writing));
            appendHiddenInput(form, "secWritingComment_" + idx, sec.writeComment || "");
            appendHiddenInput(form, "secCountingRating_" + idx, String(sec.counting));
            appendHiddenInput(form, "secCountingComment_" + idx, sec.countComment || "");
            appendHiddenInput(form, "secHomeRecommendation_" + idx, sec.homeRec || "");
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

    function capitalizeTitle(str) {
        if (!str) return "";
        return str.charAt(0).toUpperCase() + str.slice(1).toLowerCase();
    }

    /* ========================================================================
       INDIVIDUAL PUPIL FUNCTIONS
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
                "&reportDate=" + latestExistingDate + "' style='color:#B91C1C; font-weight:900; text-decoration:underline;'>kemaskini rekod sedia ada</a>.";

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
            "SASARAN UMUR " + age + " TAHUN: SKALA 4: MAHIR (PROFICIENT)";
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

        let hasGap = false;

        ['reading', 'writing', 'counting'].forEach(dom => {
            const cap = capitalize(dom);
            const topic = document.getElementById(dom + 'Topic').value;
            const scale = parseInt(document.getElementById(dom + '_scale').value || "4", 10);

            document.getElementById('prev' + cap + 'Title').innerText = topic || ('Pentaksiran ' + cap);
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
                if (benchText) benchText.innerText = 'Mencapai Penanda Aras Umur (Skala 4: Mahir (Proficient))';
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
                    benchText.innerHTML = '<strong>AMARAN JURANG PERKEMBANGAN (ALERT GURU &amp; IBU BAPA)</strong><br>' +
                        '<span style="font-weight:600;">Murid berumur ' + age + ' tahun disasarkan mencapai Skala 4: Mahir (Proficient). Skor semasa (Skala ' + scale + ') memerlukan bimbingan intervensi.</span>';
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
                bottomText.innerText = 'Semua skor mencapai penanda aras umur (Skala 4: Mahir (Proficient)).';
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