<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="util.DatabaseConnection"%>
<%@ page import="util.IconUtil"%>
<%@ page import="java.sql.*"%>
<%@ page import="java.util.*"%>
<%@ page import="java.time.*"%>
<%@ page import="java.time.format.DateTimeFormatter"%>

<%!
    public static class StudentInfo {
        public int id;
        public String name, age, cls, ic, parentName, parentPhone, parentEmail;
    }

    public static class ProgressEntry {
        public int week, readPct, readScale, writePct, writeScale, countPct, countScale;
        public String readTopic, readStatus, readNotes;
        public String writeTopic, writeStatus, writeNotes;
        public String countTopic, countStatus, countNotes;
        public String homeRec, assessor, evalDate;
    }

    private String escJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\r", "")
                .replace("\n", "\\n");
    }

    private int clampScale(int val) {
        if (val < 1) return 0;   // 0 = belum dinilai
        if (val > 5) return 5;
        return val;
    }
%>

<%
    request.setAttribute("activePage", "students");

    String[] mrMonths = Lang.months(request);

    DateTimeFormatter[] mrParsers = new DateTimeFormatter[] {
        DateTimeFormatter.ofPattern("dd-MM-yyyy"),
        DateTimeFormatter.ofPattern("yyyy-MM-dd"),
        DateTimeFormatter.ofPattern("dd/MM/yyyy"),
        DateTimeFormatter.ofPattern("yyyy/MM/dd")
    };

    List<StudentInfo> mrStudents = new ArrayList<>();
    Map<Integer, Map<String, List<ProgressEntry>>> mrStudentMonthRecords = new LinkedHashMap<>();
    Map<String, String> mrAllMonthsLabel = new LinkedHashMap<>();

    try (Connection conn = DatabaseConnection.getConnection()) {
        if (conn != null) {
            // 1. Tarik maklumat murid, kelas & penjaga dari Oracle
            String sqlStu = "SELECT s.*, c.className, p.* " +
                            "FROM STUDENT s " +
                            "LEFT JOIN CLASS c ON s.classID = c.classID " +
                            "LEFT JOIN PARENT p ON s.parentID = p.parentID " +
                            "ORDER BY s.studentID ASC";
            try (PreparedStatement ps = conn.prepareStatement(sqlStu);
                 ResultSet rs = ps.executeQuery()) {
                ResultSetMetaData meta = rs.getMetaData();
                Set<String> cols = new HashSet<>();
                for (int i = 1; i <= meta.getColumnCount(); i++) {
                    cols.add(meta.getColumnName(i).toUpperCase());
                }

                while (rs.next()) {
                    int sid = rs.getInt("STUDENTID");
                    int stuAge = (cols.contains("STUDENTAGE") && rs.getInt("STUDENTAGE") > 0)
                                 ? rs.getInt("STUDENTAGE") : 5;

                    StudentInfo st = new StudentInfo();
                    st.id = sid;
                    st.name = rs.getString("STUDENTNAME") != null ? rs.getString("STUDENTNAME") : (Lang.t(request, "Student #", "Murid #") + sid);
                    st.age = String.valueOf(stuAge);
                    st.cls = (cols.contains("CLASSNAME") && rs.getString("CLASSNAME") != null)
                             ? rs.getString("CLASSNAME") : "Kindergarten 3B";

                    String icVal = "-";
                    if (cols.contains("STUDENTIC") && rs.getString("STUDENTIC") != null && !rs.getString("STUDENTIC").trim().isEmpty()) {
                        icVal = rs.getString("STUDENTIC");
                    } else if (cols.contains("ICNUMBER") && rs.getString("ICNUMBER") != null && !rs.getString("ICNUMBER").trim().isEmpty()) {
                        icVal = rs.getString("ICNUMBER");
                    }
                    st.ic = icVal;

                    st.parentName = (cols.contains("PARENTNAME") && rs.getString("PARENTNAME") != null)
                                    ? rs.getString("PARENTNAME") : Lang.t(request, "Registered Parent", "Penjaga Berdaftar");

                    String phoneVal = "+6012-345 6789";
                    if (cols.contains("PARENTPHONENUMBER") && rs.getString("PARENTPHONENUMBER") != null) {
                        phoneVal = rs.getString("PARENTPHONENUMBER");
                    } else if (cols.contains("PARENTPHONE") && rs.getString("PARENTPHONE") != null) {
                        phoneVal = rs.getString("PARENTPHONE");
                    }
                    st.parentPhone = phoneVal;

                    st.parentEmail = (cols.contains("PARENTEMAIL") && rs.getString("PARENTEMAIL") != null)
                                     ? rs.getString("PARENTEMAIL") : "parent@keedflix.edu.my";

                    mrStudents.add(st);
                    mrStudentMonthRecords.put(sid, new LinkedHashMap<>());
                }
            }

            // 2. Tarik semua rekod pentaksiran dari LEARNINGPROGRESS
            String sqlLp = "SELECT lp.*, t.teacherName " +
                           "FROM LEARNINGPROGRESS lp " +
                           "LEFT JOIN TEACHER t ON lp.teacherID = t.teacherID " +
                           "ORDER BY lp.progressDate DESC, lp.progressID ASC";
            try (PreparedStatement ps = conn.prepareStatement(sqlLp);
                 ResultSet rs = ps.executeQuery()) {
                ResultSetMetaData meta = rs.getMetaData();
                Set<String> cols = new HashSet<>();
                for (int i = 1; i <= meta.getColumnCount(); i++) {
                    cols.add(meta.getColumnName(i).toUpperCase());
                }

                while (rs.next()) {
                    int sid = rs.getInt("STUDENTID");
                    if (!mrStudentMonthRecords.containsKey(sid)) continue;

                    String rawDate = "";
                    if (cols.contains("PROGRESSDATE") && rs.getString("PROGRESSDATE") != null) {
                        rawDate = rs.getString("PROGRESSDATE").trim();
                        if (rawDate.length() > 10 && (rawDate.charAt(10) == ' ' || rawDate.charAt(10) == 'T')) {
                            rawDate = rawDate.substring(0, 10);
                        }
                    }

                    LocalDate parsedDate = LocalDate.now();
                    for (DateTimeFormatter fmt : mrParsers) {
                        try {
                            parsedDate = LocalDate.parse(rawDate, fmt);
                            break;
                        } catch (Exception ignored) {}
                    }

                    int dom = parsedDate.getDayOfMonth();
                    int weekNum = (dom <= 7) ? 1 : (dom <= 14) ? 2 : (dom <= 21) ? 3 : 4;

                    String monthKey = String.format("%04d-%02d", parsedDate.getYear(), parsedDate.getMonthValue());
                    String monthLabel = mrMonths[parsedDate.getMonthValue() - 1] + " " + parsedDate.getYear();
                    String fullDate = parsedDate.getDayOfMonth() + " " + mrMonths[parsedDate.getMonthValue() - 1] + " " + parsedDate.getYear()
                                         + " (" + String.format("%02d-%02d-%04d", parsedDate.getDayOfMonth(), parsedDate.getMonthValue(), parsedDate.getYear()) + ")";

                    mrAllMonthsLabel.put(monthKey, monthLabel);

                    int rScale = clampScale(cols.contains("READINGRATING") ? rs.getInt("READINGRATING") : 4);
                    int wScale = clampScale(cols.contains("WRITINGRATING") ? rs.getInt("WRITINGRATING") : 4);
                    int cScale = clampScale(cols.contains("COUNTINGRATING") ? rs.getInt("COUNTINGRATING") : 4);

                    ProgressEntry rec = new ProgressEntry();
                    rec.week = weekNum;

                    rec.readTopic = (cols.contains("READINGTOPIC") && rs.getString("READINGTOPIC") != null) ? rs.getString("READINGTOPIC") : Lang.t(request, "Reading", "Membaca");
                    rec.readScale = rScale;
                    rec.readPct = rScale * 20;
                    rec.readStatus = (cols.contains("READINGSTATUS") && rs.getString("READINGSTATUS") != null) ? rs.getString("READINGSTATUS") : "Proficient";
                    rec.readNotes = (cols.contains("READINGCOMMENT") && rs.getString("READINGCOMMENT") != null) ? rs.getString("READINGCOMMENT") : Lang.t(request, "Shows positive progress.", "Menunjukkan perkembangan yang positif.");

                    rec.writeTopic = (cols.contains("WRITINGTOPIC") && rs.getString("WRITINGTOPIC") != null) ? rs.getString("WRITINGTOPIC") : Lang.t(request, "Writing", "Menulis");
                    rec.writeScale = wScale;
                    rec.writePct = wScale * 20;
                    rec.writeStatus = (cols.contains("WRITINGSTATUS") && rs.getString("WRITINGSTATUS") != null) ? rs.getString("WRITINGSTATUS") : "Proficient";
                    rec.writeNotes = (cols.contains("WRITINGCOMMENT") && rs.getString("WRITINGCOMMENT") != null) ? rs.getString("WRITINGCOMMENT") : Lang.t(request, "Shows positive progress.", "Menunjukkan perkembangan yang positif.");

                    rec.countTopic = (cols.contains("COUNTINGTOPIC") && rs.getString("COUNTINGTOPIC") != null) ? rs.getString("COUNTINGTOPIC") : Lang.t(request, "Counting", "Mengira");
                    rec.countScale = cScale;
                    rec.countPct = cScale * 20;
                    rec.countStatus = (cols.contains("COUNTINGSTATUS") && rs.getString("COUNTINGSTATUS") != null) ? rs.getString("COUNTINGSTATUS") : "Proficient";
                    rec.countNotes = (cols.contains("COUNTINGCOMMENT") && rs.getString("COUNTINGCOMMENT") != null) ? rs.getString("COUNTINGCOMMENT") : Lang.t(request, "Shows positive progress.", "Menunjukkan perkembangan yang positif.");

                    rec.homeRec = (cols.contains("HOMERECOMMENDATION") && rs.getString("HOMERECOMMENDATION") != null) ? rs.getString("HOMERECOMMENDATION") : "";
                    rec.assessor = (cols.contains("TEACHERNAME") && rs.getString("TEACHERNAME") != null) ? rs.getString("TEACHERNAME") : "Eleanor Ward";
                    rec.evalDate = fullDate;

                    mrStudentMonthRecords.get(sid)
                        .computeIfAbsent(monthKey, k -> new ArrayList<>())
                        .add(rec);
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }

    LocalDate nowMr = LocalDate.now();
    String currentMonthKey = String.format("%04d-%02d", nowMr.getYear(), nowMr.getMonthValue());
    String currentMonthLabel = mrMonths[nowMr.getMonthValue() - 1] + " " + nowMr.getYear();
    mrAllMonthsLabel.putIfAbsent(currentMonthKey, currentMonthLabel);

    String paramStuId = request.getParameter("studentId");
    if (paramStuId == null || paramStuId.trim().isEmpty()) {
        paramStuId = request.getParameter("studentID");
    }

    StudentInfo selectedStu = !mrStudents.isEmpty() ? mrStudents.get(0) : null;
    if (paramStuId != null && !paramStuId.trim().isEmpty()) {
        try {
            int reqId = Integer.parseInt(paramStuId.trim());
            for (StudentInfo s : mrStudents) {
                if (s.id == reqId) {
                    selectedStu = s;
                    break;
                }
            }
        } catch (NumberFormatException ignored) {}
    }

    String defaultStuId = (selectedStu != null) ? String.valueOf(selectedStu.id) : "";
    String defaultStuDisplay = (selectedStu != null) ? (selectedStu.name + " (" + selectedStu.cls + ")") : Lang.t(request, "Selected Student", "Murid Dipilih");
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Keedflix Centre - <%= Lang.t(request, "Monthly Progress Report", "Laporan Perkembangan Bulanan") %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/studentDirectory.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/monthlyReport.css">
</head>
<body>

    <div class="app-layout">
        <!-- SIDEBAR -->
        <aside class="app-sidebar-wrapper">
            <jsp:include page="sidebar.jsp" />
        </aside>

        <!-- MAIN CONTENT -->
        <main class="app-main-wrapper">
            <div class="app-header-wrapper">
                <jsp:include page="header.jsp" />
            </div>

            <div class="app-content-body">
                <div class="mr-root" id="monthlyReportPage">

                    <!-- 1. Banner Tajuk -->
                    <div class="mr-banner-card">
                        <div class="mr-banner-left">
                            <span class="mr-console-tag"><%= Lang.t(request, "Monthly Assessment Report", "Laporan Penilaian Bulanan") %></span>
                            <h1 class="mr-banner-title"><%= Lang.t(request, "Generate Monthly Progress Report", "Laporan Perkembangan Bulanan") %></h1>
                            <p class="mr-banner-sub" id="mrHeaderSubText">
                                <%= Lang.t(request, "Student Progress Report", "Laporan Maklumat Perkembangan Murid") %> &middot; <%= currentMonthLabel %>
                            </p>
                        </div>

                        <div class="mr-header-actions">
                            <button type="button" class="mr-btn-pill" onclick="goBackPage()">
                                <span>&larr;</span>
                                <span><%= Lang.t(request, "Back to Directory", "Kembali ke Direktori") %></span>
                            </button>
                            <button type="button" class="mr-btn-pill mr-btn-yellow" onclick="window.print()">
                                <%= IconUtil.icon("Printer", "icon-xs") %>
                                <span><%= Lang.t(request, "Print (PDF)", "Cetak (PDF)") %></span>
                            </button>
                        </div>
                    </div>

                    <!-- 2. Bar Penapis Student & Bulan -->
                    <div class="mr-filter-card">
                        <div class="mr-filter-group">
                            <span class="mr-filter-label"><%= Lang.t(request, "STUDENT:", "MURID:") %></span>
                            <input type="hidden" id="mrSelectedStudentId" value="<%= defaultStuId %>" />
                            <div class="mr-locked-pill" title="<%= Lang.t(request, "Locked to the selected student", "Dikunci kepada murid yang dipilih") %>">
                                <%= IconUtil.icon("Lock", "icon-xs") %>
                                <span id="mrLockedStudentText"><%= defaultStuDisplay %></span>
                            </div>
                        </div>

                        <div class="mr-filter-group">
                            <label class="mr-filter-label" for="mrMonthSelect"><%= Lang.t(request, "ASSESSMENT MONTH:", "BULAN PENILAIAN:") %></label>
                            <select id="mrMonthSelect" class="mr-select" onchange="renderMonthlyReport()">
                                <% for (Map.Entry<String, String> mEntry : mrAllMonthsLabel.entrySet()) { %>
                                    <option value="<%= mEntry.getKey() %>" <%= mEntry.getKey().equals(currentMonthKey) ? "selected" : "" %>>
                                        <%= mEntry.getValue() %>
                                    </option>
                                <% } %>
                            </select>
                        </div>
                    </div>

                    <!-- 3. Kad Utama Kertas Laporan Rasmi -->
                    <div class="mr-page-shell">
                        <div class="mr-content-area">
                            <div class="mr-paper-sheet" id="mrPaperContent"></div>
                        </div>

                        <div class="mr-page-footer">
                            <div class="mr-footer-note">
                                <span class="mr-check-badge">&#10003;</span>
                                <span><%= Lang.t(request, "Report ready for PDF export or classroom filing.", "Laporan sedia untuk dicetak (PDF) atau disimpan dalam fail.") %></span>
                            </div>
                        </div>
                    </div>

                </div>
            </div>
        </main>
    </div>

<script>
    const MR_CTX = "${pageContext.request.contextPath}";

    const MR_MONTH_LABELS = {
        <% boolean firstM = true;
           for (Map.Entry<String, String> e : mrAllMonthsLabel.entrySet()) {
               if (!firstM) out.print(",");
               firstM = false; %>
               "<%= escJson(e.getKey()) %>": "<%= escJson(e.getValue()) %>"
        <% } %>
    };

    const MR_DATA = {
        <% boolean firstS = true;
           for (StudentInfo st : mrStudents) {
               if (!firstS) out.print(",");
               firstS = false;
               Map<String, List<ProgressEntry>> mMap = mrStudentMonthRecords.get(st.id);
        %>
        "<%= st.id %>": {
            name: "<%= escJson(st.name) %>",
            age: "<%= escJson(st.age) %>",
            cls: "<%= escJson(st.cls) %>",
            ic: "<%= escJson(st.ic) %>",
            parentName: "<%= escJson(st.parentName) %>",
            parentPhone: "<%= escJson(st.parentPhone) %>",
            parentEmail: "<%= escJson(st.parentEmail) %>",
            months: {
                <% if (mMap != null) {
                       boolean firstMk = true;
                       for (Map.Entry<String, List<ProgressEntry>> mk : mMap.entrySet()) {
                           if (!firstMk) out.print(",");
                           firstMk = false; %>
                           "<%= escJson(mk.getKey()) %>": [
                               <% boolean firstR = true;
                                  for (ProgressEntry r : mk.getValue()) {
                                      if (!firstR) out.print(",");
                                      firstR = false; %>
                                      {
                                          week: <%= r.week %>,
                                          readTopic: "<%= escJson(r.readTopic) %>",
                                          readScale: <%= r.readScale %>,
                                          readPct: <%= r.readPct %>,
                                          readStatus: "<%= escJson(r.readStatus) %>",
                                          readNotes: "<%= escJson(r.readNotes) %>",
                                          writeTopic: "<%= escJson(r.writeTopic) %>",
                                          writeScale: <%= r.writeScale %>,
                                          writePct: <%= r.writePct %>,
                                          writeStatus: "<%= escJson(r.writeStatus) %>",
                                          writeNotes: "<%= escJson(r.writeNotes) %>",
                                          countTopic: "<%= escJson(r.countTopic) %>",
                                          countScale: <%= r.countScale %>,
                                          countPct: <%= r.countPct %>,
                                          countStatus: "<%= escJson(r.countStatus) %>",
                                          countNotes: "<%= escJson(r.countNotes) %>",
                                          homeRec: "<%= escJson(r.homeRec) %>",
                                          assessor: "<%= escJson(r.assessor) %>",
                                          evalDate: "<%= escJson(r.evalDate) %>"
                                      }
                               <% } %>
                           ]
                <%     }
                   } %>
            }
        }
        <% } %>
    };

    function initMonthlyReportPage() {
        const params = new URLSearchParams(window.location.search);
        const urlStuId = params.get("studentId") || params.get("studentID");
        const urlMonth = params.get("month");

        const stuInput = document.getElementById('mrSelectedStudentId');
        const lockedText = document.getElementById('mrLockedStudentText');
        const monthSelect = document.getElementById('mrMonthSelect');

        if (urlStuId && MR_DATA[urlStuId] && stuInput) {
            stuInput.value = String(urlStuId);
        }

        const sObj = MR_DATA[stuInput.value];
        if (sObj) {
            if (lockedText) {
                lockedText.innerText = sObj.name + " (" + sObj.cls + ")";
            }
            if (urlMonth && monthSelect) {
                monthSelect.value = urlMonth;
            } else if (sObj.months) {
                const availableMonths = Object.keys(sObj.months);
                if (availableMonths.length > 0 && !sObj.months[monthSelect.value]) {
                    monthSelect.value = availableMonths[0];
                }
            }
        }

        renderMonthlyReport();
    }

    function goBackPage() {
        window.location.href = MR_CTX + "/StudentDirectoryServlet";
    }

    // Tambah satu skor ke dalam minggu. Jika ada beberapa rekod dalam minggu yang sama, skor dipuratakan.
    function addScore(week, area, scale, note) {
        if (scale > 0) {
            week[area + "Sum"] = (week[area + "Sum"] || 0) + scale;
            week[area + "Cnt"] = (week[area + "Cnt"] || 0) + 1;
            week[area + "Scale"] = week[area + "Sum"] / week[area + "Cnt"];
            week[area + "Pct"] = week[area + "Scale"] * 20;
        }
        const text = (note || "").trim();
        if (text !== "" && week[area + "Notes"].indexOf(text) === -1) {
            week[area + "Notes"] += (week[area + "Notes"] ? " " : "") + text;
        }
    }

    // 4 -> "4", 4.5 -> "4.5", 3.75 -> "3.75"
    function showScale(n) {
        return String(Number(n.toFixed(2)));
    }

    function renderMonthlyReport() {
        const stuId = document.getElementById('mrSelectedStudentId').value;
        const monthKey = document.getElementById('mrMonthSelect').value;
        const monthText = MR_MONTH_LABELS[monthKey] || monthKey;

        const student = MR_DATA[stuId];
        if (!student) return;

        document.getElementById('mrHeaderSubText').innerText =
            "<%= Lang.t(request, "Student Progress Report", "Laporan Maklumat Perkembangan Murid") %> \u00B7 " + monthText + " \u00B7 <%= Lang.t(request, "Age ", "Kanak-Kanak ") %>" + student.age + "<%= Lang.t(request, "", " Tahun") %>";

        const rawRecords = (student.months && student.months[monthKey]) ? student.months[monthKey] : [];

        const weeksMap = {
            1: { hasData: false, readScale: 0, readPct: 0, readNotes: "", writeScale: 0, writePct: 0, writeNotes: "", countScale: 0, countPct: 0, countNotes: "", cadangan: [] },
            2: { hasData: false, readScale: 0, readPct: 0, readNotes: "", writeScale: 0, writePct: 0, writeNotes: "", countScale: 0, countPct: 0, countNotes: "", cadangan: [] },
            3: { hasData: false, readScale: 0, readPct: 0, readNotes: "", writeScale: 0, writePct: 0, writeNotes: "", countScale: 0, countPct: 0, countNotes: "", cadangan: [] },
            4: { hasData: false, readScale: 0, readPct: 0, readNotes: "", writeScale: 0, writePct: 0, writeNotes: "", countScale: 0, countPct: 0, countNotes: "", cadangan: [] }
        };

        let assessorName = "Eleanor Ward";
        let evalDate = "15 " + monthText;

        rawRecords.forEach(function(r, idx) {
            const wk = (r.week >= 1 && r.week <= 4) ? r.week : 1;
            const target = weeksMap[wk];
            target.hasData = true;
            addScore(target, "read", Number(r.readScale), r.readNotes);

            addScore(target, "write", Number(r.writeScale), r.writeNotes);

            addScore(target, "count", Number(r.countScale), r.countNotes);

            if (r.homeRec && r.homeRec.trim() !== "" && target.cadangan.indexOf(r.homeRec.trim()) === -1) {
                target.cadangan.push(r.homeRec.trim());
            }
            // Rekod disusun dari yang terbaharu, jadi ambil guru dan tarikh rekod pertama
            if (idx === 0) {
                if (r.assessor) assessorName = r.assessor;
                if (r.evalDate) evalDate = r.evalDate;
            }
        });

        let rowsHtml = "";
        let sumReadScale = 0, sumReadPct = 0, cntRead = 0;
        let sumWriteScale = 0, sumWritePct = 0, cntWrite = 0;
        let sumCountScale = 0, sumCountPct = 0, cntCount = 0;

        for (let w = 1; w <= 4; w++) {
            const wkObj = weeksMap[w];

            if (wkObj.hasData) {
                if (wkObj.readScale > 0) { sumReadScale += wkObj.readScale; sumReadPct += wkObj.readPct; cntRead++; }
                if (wkObj.writeScale > 0) { sumWriteScale += wkObj.writeScale; sumWritePct += wkObj.writePct; cntWrite++; }
                if (wkObj.countScale > 0) { sumCountScale += wkObj.countScale; sumCountPct += wkObj.countPct; cntCount++; }
            }

            const rScoreCell = wkObj.readScale > 0
                ? '<td class="mr-td-score"><div class="mr-score-read">' + showScale(wkObj.readScale) + '/5</div><div class="mr-score-pct">(' + Math.round(wkObj.readPct) + '%)</div></td>'
                : '<td class="mr-td-dash">-</td>';

            const wScoreCell = wkObj.writeScale > 0
                ? '<td class="mr-td-score"><div class="mr-score-write">' + showScale(wkObj.writeScale) + '/5</div><div class="mr-score-pct">(' + Math.round(wkObj.writePct) + '%)</div></td>'
                : '<td class="mr-td-dash">-</td>';

            const cScoreCell = wkObj.countScale > 0
                ? '<td class="mr-td-score"><div class="mr-score-count">' + showScale(wkObj.countScale) + '/5</div><div class="mr-score-pct">(' + Math.round(wkObj.countPct) + '%)</div></td>'
                : '<td class="mr-td-dash">-</td>';

            const rNoteCell = wkObj.hasData ? '<td class="mr-td-text">' + (wkObj.readNotes || "-") + '</td>' : '<td class="mr-td-dash">-</td>';
            const wNoteCell = wkObj.hasData ? '<td class="mr-td-text">' + (wkObj.writeNotes || "-") + '</td>' : '<td class="mr-td-dash">-</td>';
            const cNoteCell = wkObj.hasData ? '<td class="mr-td-text">' + (wkObj.countNotes || "-") + '</td>' : '<td class="mr-td-dash">-</td>';

            const cadanganText = wkObj.cadangan.length > 0 ? wkObj.cadangan.join(" ") : "-";
            const cadanganCell = (cadanganText !== "-")
                ? '<td class="mr-td-text">' + cadanganText + '</td>'
                : '<td class="mr-td-dash">-</td>';

            rowsHtml += '<tr>' +
                '<td class="mr-td-week"><%= Lang.t(request, "Week", "Minggu") %> ' + w + '</td>' +
                rScoreCell + wScoreCell + cScoreCell +
                rNoteCell + wNoteCell + cNoteCell +
                cadanganCell +
            '</tr>';
        }

        const totalEvaluations = cntRead + cntWrite + cntCount;

        const avgReadCell = cntRead > 0
            ? '<td class="mr-td-score"><div class="mr-score-read">' + (sumReadScale / cntRead).toFixed(2) + '/5</div><div class="mr-score-pct">(' + Math.round(sumReadPct / cntRead) + '%)</div></td>'
            : '<td class="mr-td-dash">-</td>';

        const avgWriteCell = cntWrite > 0
            ? '<td class="mr-td-score"><div class="mr-score-write">' + (sumWriteScale / cntWrite).toFixed(2) + '/5</div><div class="mr-score-pct">(' + Math.round(sumWritePct / cntWrite) + '%)</div></td>'
            : '<td class="mr-td-dash">-</td>';

        const avgCountCell = cntCount > 0
            ? '<td class="mr-td-score"><div class="mr-score-count">' + (sumCountScale / cntCount).toFixed(2) + '/5</div><div class="mr-score-pct">(' + Math.round(sumCountPct / cntCount) + '%)</div></td>'
            : '<td class="mr-td-dash">-</td>';

        let overallSummaryCell = "";
        if (totalEvaluations > 0) {
            const overallScale = ((sumReadScale + sumWriteScale + sumCountScale) / totalEvaluations).toFixed(2);
            const overallPct = Math.round((sumReadPct + sumWritePct + sumCountPct) / totalEvaluations);
            overallSummaryCell =
                '<td colspan="4" class="mr-summary-overall">' +
                    '<%= Lang.t(request, "Overall Average:", "Purata Keseluruhan:") %> ' + overallScale + ' / 5 &nbsp;|&nbsp; <%= Lang.t(request, "Overall Percentage:", "Peratus Keseluruhan:") %> ' + overallPct + '%' +
                '</td>';
        } else {
            overallSummaryCell =
                '<td colspan="4" class="mr-summary-empty">' +
                    '<%= Lang.t(request, "No assessment records for", "Tiada rekod pentaksiran direkodkan bagi bulan") %> ' + monthText + '.' +
                '</td>';
        }

        document.getElementById('mrPaperContent').innerHTML =
            '<div class="mr-letterhead">' +
                '<div class="mr-brand-left">' +
                    '<img src="' + MR_CTX + '/images/logo_A2_blok_2baris.png" alt="Keedflix Logo" class="mr-report-logo" />' +
                '</div>' +

                '<div class="mr-address-right">' +
                    '<strong>KEEDFLIX KINDERGARTEN CENTRE</strong>' +
                    '<%= Lang.t(request, "EARLY CHILDHOOD EDUCATION UNIT (KSPK)", "UNIT PENDIDIKAN AWAL KANAK-KANAK (KSPK)") %><br>' +
                    'NO. 18, JALAN PENDIDIKAN 3, TAMAN ILMU,<br>' +
                    '43000 KAJANG, SELANGOR DARUL EHSAN,<br>' +
                    'MALAYSIA<br>' +
                    'TEL : 03-8925 4100<br>' +
                    '<%= Lang.t(request, "EMAIL", "E-MEL") %> : admin@keedflixcentre.edu.my' +
                '</div>' +
            '</div>' +

            '<div class="mr-title-box">' +
                '<h2><%= Lang.t(request, "STUDENT PROGRESS REPORT", "LAPORAN MAKLUMAT PERKEMBANGAN MURID") %></h2>' +
                '<p>(<%= Lang.t(request, "Assessment Period:", "Tempoh Penilaian:") %> ' + monthText + ' &middot; <%= Lang.t(request, "Age ", "Kanak-Kanak ") %>' + student.age + '<%= Lang.t(request, "", " Tahun") %>)</p>' +
            '</div>' +

            '<div class="mr-meta-grid">' +
                '<div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "Name", "Nama") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">' + student.name + '</span>' +
                    '</div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "Age / Class", "Umur / Kelas") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">' + student.age + ' <%= Lang.t(request, "years old", "Tahun") %> &middot; ' + student.cls + '</span>' +
                    '</div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "IC / Certificate No.", "No. K/P / Sijil") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">' + student.ic + '</span>' +
                    '</div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "Assessment place", "Tempat penilaian") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">Keedflix Kindergarten Centre</span>' +
                    '</div>' +
                '</div>' +

                '<div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "Parent/guardian name", "Nama ibu bapa/penjaga") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">' + student.parentName + '</span>' +
                    '</div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "Phone number", "Nombor telefon") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">' + student.parentPhone + '</span>' +
                    '</div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "Parent email", "E-mel penjaga") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">' + student.parentEmail + '</span>' +
                    '</div>' +
                    '<div class="mr-meta-row">' +
                        '<span class="mr-meta-lbl"><%= Lang.t(request, "Assessment month", "Bulan penilaian") %></span>' +
                        '<span class="mr-meta-colon">:</span>' +
                        '<span class="mr-meta-val">' + monthText + '</span>' +
                    '</div>' +
                '</div>' +
            '</div>' +

            '<div class="mr-instruction-bar">' +
                '<div><strong><%= Lang.t(request, "Instructions:", "Arahan:") %></strong> <%= Lang.t(request, "Assessment uses a", "Penilaian menggunakan") %> <strong><%= Lang.t(request, "Rating Scale of 1 to 5", "Skala Rating 1 hingga 5") %></strong> <%= Lang.t(request, "for the 3 core learning areas.", "bagi 3 domain teras pembelajaran.") %></div>' +
                '<div class="mr-scale-hint"><%= Lang.t(request, "Scale: 1 = Not Yet Mastered", "Skala: 1 = Belum Menguasai") %> &middot; 5 = <%= Lang.t(request, "Excellent", "Sangat Baik") %></div>' +
            '</div>' +

            '<div class="mr-table-wrap">' +
                '<table class="mr-matrix-table">' +
                    '<thead>' +
                        '<tr>' +
                            '<th rowspan="2" class="mr-th-minggu"><%= Lang.t(request, "WEEK", "MINGGU") %></th>' +
                            '<th colspan="3" class="mr-th-group-rating"><%= Lang.t(request, "AREA / RATING (1-5)", "DOMAIN / RATING (1-5)") %></th>' +
                            '<th colspan="3" class="mr-th-group-komen"><%= Lang.t(request, "TEACHER COMMENTS (3 AREAS)", "KOMEN GURU (3 DOMAIN)") %></th>' +
                            '<th rowspan="2" class="mr-th-cadangan"><%= Lang.t(request, "SUGGESTIONS", "CADANGAN") %></th>' +
                        '</tr>' +
                        '<tr>' +
                            '<th class="mr-th-read"><%= Lang.t(request, "Reading", "Membaca") %></th>' +
                            '<th class="mr-th-write"><%= Lang.t(request, "Writing", "Menulis") %></th>' +
                            '<th class="mr-th-count"><%= Lang.t(request, "Counting", "Mengira") %></th>' +
                            '<th class="mr-th-read"><%= Lang.t(request, "Reading Comment", "Komen Membaca") %></th>' +
                            '<th class="mr-th-write"><%= Lang.t(request, "Writing Comment", "Komen Menulis") %></th>' +
                            '<th class="mr-th-count"><%= Lang.t(request, "Counting Comment", "Komen Mengira") %></th>' +
                        '</tr>' +
                    '</thead>' +
                    '<tbody>' +
                        rowsHtml +
                        '<tr class="mr-summary-row">' +
                            '<td class="mr-summary-lbl"><%= Lang.t(request, "Total Average &amp;<br>Percentage", "Purata &amp;<br>Peratus") %></td>' +
                            avgReadCell +
                            avgWriteCell +
                            avgCountCell +
                            overallSummaryCell +
                        '</tr>' +
                    '</tbody>' +
                '</table>' +
            '</div>' +

            '<p class="mr-footnote">' +
                '* <%= Lang.t(request, "Based on continuous observation and assessment in Reading, Writing and Counting for", "Rekod berdasarkan pemerhatian dan pentaksiran berterusan merentasi domain Reading, Writing dan Counting bagi bulan") %> ' + monthText + '.' +
            '</p>' +

            '<div class="mr-sign-grid">' +
                '<span class="mr-sign-lbl"><%= Lang.t(request, "Assessor signature", "Tandatangan penilai") %></span>' +
                '<span class="mr-meta-colon">:</span>' +
                '<span class="mr-sign-cursive">' + assessorName + '</span>' +

                '<span class="mr-sign-lbl"><%= Lang.t(request, "Name", "Nama") %></span>' +
                '<span class="mr-meta-colon">:</span>' +
                '<span class="mr-meta-val">' + assessorName + '</span>' +

                '<span class="mr-sign-lbl"><%= Lang.t(request, "Assessment date", "Tarikh penilaian") %></span>' +
                '<span class="mr-meta-colon">:</span>' +
                '<span class="mr-meta-val">' + evalDate + '</span>' +
            '</div>';
    }

    document.addEventListener("DOMContentLoaded", initMonthlyReportPage);
</script>

<jsp:include page="icons.jsp" />
</body>
</html>