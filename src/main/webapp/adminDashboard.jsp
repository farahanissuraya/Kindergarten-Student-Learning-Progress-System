<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="bean.Teacher"%>
<%@ page import="util.IconUtil"%>
<%@ page import="java.util.ArrayList"%>
<%@ page import="java.util.HashMap"%>
<%@ page import="java.util.List"%>
<%@ page import="java.util.Locale"%>
<%@ page import="java.time.LocalDate"%>
<%@ page import="java.time.LocalTime"%>

<%!
    private String escHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;");
    }

    private String shortClassLabel(String className) {
        if (className == null) return "";
        return className.replaceAll("(?i)Kindergarten\\s*", "").trim();
    }

    private String radarPoint(double value, double angleDeg) {
        double clamped = Math.max(0.0, Math.min(5.0, value));
        double r = (clamped / 5.0) * 86.0;
        double rad = Math.toRadians(angleDeg);
        double x = 150.0 + r * Math.cos(rad);
        double y = 148.0 + r * Math.sin(rad);
        return String.format(Locale.US, "%.1f,%.1f", x, y);
    }

    private double radarX(double value, double angleDeg) {
        double clamped = Math.max(0.0, Math.min(5.0, value));
        double r = (clamped / 5.0) * 86.0;
        return 150.0 + r * Math.cos(Math.toRadians(angleDeg));
    }

    private double radarY(double value, double angleDeg) {
        double clamped = Math.max(0.0, Math.min(5.0, value));
        double r = (clamped / 5.0) * 86.0;
        return 148.0 + r * Math.sin(Math.toRadians(angleDeg));
    }
%>

<%
    // 1. Maklumat Admin daripada Session
    Teacher loggedInTeacher = (Teacher) session.getAttribute("user");

    String adminName = (String) session.getAttribute("teacherName");
    if (adminName == null || adminName.isBlank()) {
        adminName = (String) session.getAttribute("userName");
    }
    if ((adminName == null || adminName.isBlank()) && loggedInTeacher != null) {
        adminName = loggedInTeacher.getTeacherName();
    }
    if (adminName == null || adminName.isBlank()) {
        adminName = "Principal Ward";
    }

    // 2. Ucapan & Tarikh Kitaran Semasa
    LocalDate today = LocalDate.now();
    LocalTime nowTime = LocalTime.now();
    String greetingText = Lang.t(request, "Good morning", "Selamat pagi");
    if (nowTime.getHour() >= 12 && nowTime.getHour() < 18) {
        greetingText = Lang.t(request, "Good afternoon", "Selamat petang");
    } else if (nowTime.getHour() >= 18) {
        greetingText = Lang.t(request, "Good evening", "Selamat malam");
    }

    int weekOfMonth = Math.min(4, ((today.getDayOfMonth() - 1) / 7) + 1);
    String currentMonthTitle = Lang.months(request)[today.getMonthValue() - 1];
    String currentMonthUpper = currentMonthTitle.toUpperCase();
    String topDateKicker = Lang.days(request)[today.getDayOfWeek().getValue()].toUpperCase() + ", "
            + today.getDayOfMonth() + " " + currentMonthUpper + " " + today.getYear()
            + " · " + Lang.t(request, "" + currentMonthUpper + " CYCLE", "KITARAN " + currentMonthUpper + "")
            + " · " + Lang.t(request, "WEEK " + weekOfMonth + " OF 4", "MINGGU " + weekOfMonth + " DARIPADA 4");

    // 3. Data daripada Servlet
    Integer totalTeachers = (Integer) request.getAttribute("totalTeachers");
    Integer assignedTeachers = (Integer) request.getAttribute("assignedTeachers");
    Integer totalParents = (Integer) request.getAttribute("totalParents");
    Integer totalStudents = (Integer) request.getAttribute("totalStudents");
    Integer classesCompleted = (Integer) request.getAttribute("classesCompleted");
    Integer classesInDraft = (Integer) request.getAttribute("classesInDraft");
    Integer classesNotStarted = (Integer) request.getAttribute("classesNotStarted");

    if (totalTeachers == null) totalTeachers = 0;
    if (assignedTeachers == null) assignedTeachers = 0;
    if (totalParents == null) totalParents = 0;
    if (totalStudents == null) totalStudents = 0;
    if (classesCompleted == null) classesCompleted = 0;
    if (classesInDraft == null) classesInDraft = 0;
    if (classesNotStarted == null) classesNotStarted = 0;

    List classList = (List) request.getAttribute("classList");
    if (classList == null) classList = new ArrayList();

    List radarSeries = (List) request.getAttribute("radarSeries");
    if (radarSeries == null) radarSeries = new ArrayList();

    List activityFeed = (List) request.getAttribute("activityFeed");
    if (activityFeed == null) activityFeed = new ArrayList();

    // Fallback selamat jika Radar atau Aktiviti masih tiada rekod DB
    if (radarSeries.isEmpty()) {
        HashMap r1 = new HashMap();
        r1.put("shortName", "4A"); r1.put("read", 3.0); r1.put("write", 3.0); r1.put("count", 4.0);
        r1.put("stroke", "#D97706"); r1.put("fill", "rgba(251, 191, 36, 0.22)"); r1.put("shape", "triangle");
        radarSeries.add(r1);

        HashMap r2 = new HashMap();
        r2.put("shortName", "5B"); r2.put("read", 4.0); r2.put("write", 3.8); r2.put("count", 4.0);
        r2.put("stroke", "#6D28D9"); r2.put("fill", "rgba(124, 58, 237, 0.20)"); r2.put("shape", "circle");
        radarSeries.add(r2);

        HashMap r3 = new HashMap();
        r3.put("shortName", "6A"); r3.put("read", 5.0); r3.put("write", 4.0); r3.put("count", 4.0);
        r3.put("stroke", "#0D9488"); r3.put("fill", "rgba(20, 184, 166, 0.22)"); r3.put("shape", "square");
        radarSeries.add(r3);
    }

    if (activityFeed.isEmpty()) {
        activityFeed.add(new String[]{Lang.t(request, "Yesterday 21:14", "Semalam 21:14"), Lang.t(request, "Clara Davis saved a draft assessment for Kindergarten 5B, Week 2.", "Clara Davis menyimpan draf penilaian Kindergarten 5B, Minggu 2.")});
        activityFeed.add(new String[]{Lang.t(request, "7 Dec", "7 Dis"), Lang.t(request, "Clara Davis posted an announcement to everyone.", "Clara Davis menyiarkan pengumuman kepada semua audiens.")});
        activityFeed.add(new String[]{"30 Nov", Lang.t(request, "Clara Davis posted and pinned an event.", "Clara Davis menyiarkan acara dan menyematkannya.")});
        activityFeed.add(new String[]{Lang.t(request, "Oct 2026", "Okt 2026"), adminName + Lang.t(request, " approved the October 2026 cycle.", " mengesahkan kitaran Oktober 2026.")});
    }

    int totalClasses = classList.size();
    int unassignedTeachers = Math.max(0, totalTeachers - assignedTeachers);

    List shortClassNames = new ArrayList();
    for (Object obj : classList) {
        HashMap c = (HashMap) obj;
        shortClassNames.add(shortClassLabel((String) c.get("className")));
    }
    String classNamesSummary = shortClassNames.isEmpty()
            ? Lang.t(request, "No registered classes", "Tiada kelas berdaftar")
            : "Kindergarten " + String.join(", ", shortClassNames);

    List readBreakdown = new ArrayList();
    List writeBreakdown = new ArrayList();
    List countBreakdown = new ArrayList();
    for (Object obj : radarSeries) {
        HashMap sr = (HashMap) obj;
        String sn = (String) sr.get("shortName");
        readBreakdown.add(sn + " " + String.format(Locale.US, "%.1f", (Double) sr.get("read")));
        writeBreakdown.add(sn + " " + String.format(Locale.US, "%.1f", (Double) sr.get("write")));
        countBreakdown.add(sn + " " + String.format(Locale.US, "%.1f", (Double) sr.get("count")));
    }

    // Disimpan sebagai yyyy-MM supaya boleh dipaparkan ikut bahasa semasa
    String lastCertifiedLabel = (session.getAttribute("lastCertifiedLabel") != null)
            ? session.getAttribute("lastCertifiedLabel").toString()
            : "2026-10";
    if (lastCertifiedLabel.matches("[0-9]{4}-(0[1-9]|1[0-2])")) {
        lastCertifiedLabel = Lang.monthsShort(request)[Integer.parseInt(lastCertifiedLabel.substring(5)) - 1].toUpperCase()
                + " " + lastCertifiedLabel.substring(0, 4);
    }
    boolean canCertifyNow = (totalClasses > 0 && classesCompleted == totalClasses);
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Keedflix Centre - <%= Lang.t(request, "Admin Platform", "Portal Pentadbir") %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/adminDashboard.css?v=2">
</head>
<body>

    <div class="app-layout">

        <!-- 1. LEFT: SIDEBAR (TIDAK DIUSIK) -->
        <aside class="app-sidebar-wrapper">
            <jsp:include page="sidebar.jsp" />
        </aside>

        <!-- 2. RIGHT: MAIN (HEADER + CONTENT) -->
        <main class="app-main-wrapper">

            <!-- A. HEADER SECTION -->
            <div class="app-header-wrapper">
                <jsp:include page="header.jsp" />
            </div>

            <!-- B. DASHBOARD CONTENT BODY -->
            <div class="app-content-body">
                <div class="admin-platform-root" id="admin-platform-root">

                    <!-- 1. UCAPAN SELAMAT & TARIKH KITARAN -->
                    <header class="adm-greeting-block">
                        <div class="adm-kicker"><%= escHtml(topDateKicker) %></div>
                        <h1 class="adm-welcome-title"><%= escHtml(greetingText) %>, <%= escHtml(adminName) %></h1>
                        <p class="adm-welcome-sub"><%= Lang.t(request, "Your school summary for today.", "Ringkasan sekolah anda hari ini.") %></p>
                    </header>

                    <!-- 2. EMPAT KAD STATISTIK UTAMA -->
                    <section class="adm-stats-grid">
                        <!-- MURID -->
                        <div class="adm-stat-card">
                            <div class="adm-stat-top">
                                <span class="adm-stat-label"><%= Lang.t(request, "STUDENTS", "MURID") %></span>
                                <div class="adm-stat-icon yellow">
                                    <%= IconUtil.icon("Users", "icon-xs") %>
                                </div>
                            </div>
                            <div class="adm-stat-value"><%= totalStudents %></div>
                            <div class="adm-stat-foot"><%= Lang.t(request, "Enrolled in", "Berdaftar dalam") %> <%= totalClasses %> <%= Lang.t(request, "classes", "kelas") %></div>
                        </div>

                        <!-- IBU BAPA -->
                        <div class="adm-stat-card">
                            <div class="adm-stat-top">
                                <span class="adm-stat-label"><%= Lang.t(request, "PARENTS", "IBU BAPA") %></span>
                                <div class="adm-stat-icon pink">
                                    <%= IconUtil.icon("Heart", "icon-xs") %>
                                </div>
                            </div>
                            <div class="adm-stat-value"><%= totalParents %></div>
                            <div class="adm-stat-foot"><%= Lang.t(request, "Parents and guardians linked to students", "Ibu bapa dan penjaga, dipautkan kepada murid") %></div>
                        </div>

                        <!-- GURU -->
                        <div class="adm-stat-card">
                            <div class="adm-stat-top">
                                <span class="adm-stat-label"><%= Lang.t(request, "TEACHERS", "GURU") %></span>
                                <div class="adm-stat-icon purple">
                                    <%= IconUtil.icon("User", "icon-xs") %>
                                </div>
                            </div>
                            <div class="adm-stat-value"><%= totalTeachers %></div>
                            <div class="adm-stat-foot"><%= assignedTeachers %> <%= Lang.t(request, "with a class", "mengendalikan kelas") %>, <%= unassignedTeachers %> <%= Lang.t(request, "not assigned", "belum ditugaskan") %></div>
                        </div>

                        <!-- KELAS -->
                        <div class="adm-stat-card">
                            <div class="adm-stat-top">
                                <span class="adm-stat-label"><%= Lang.t(request, "CLASSES", "KELAS") %></span>
                                <div class="adm-stat-icon mint">
                                    <%= IconUtil.icon("BookOpen", "icon-xs") %>
                                </div>
                            </div>
                            <div class="adm-stat-value"><%= totalClasses %></div>
                            <div class="adm-stat-foot"><%= escHtml(classNamesSummary) %></div>
                        </div>
                    </section>

                    <!-- 3. BARIS TENGAH: SENARAI KELAS & LAPORAN BULANAN -->
                    <section class="adm-mid-grid">
                        <!-- KIRI: SENARAI KELAS -->
                        <div class="adm-panel-card">
                            <div class="adm-panel-head">
                                <h2 class="adm-panel-title"><%= Lang.t(request, "Class list", "Senarai kelas") %></h2>
                                <span class="adm-pill-tag"><%= totalClasses %> <%= Lang.t(request, "CLASSES", "KELAS") %></span>
                            </div>

                            <div class="class-list-header">
                                <span><%= Lang.t(request, "CLASS", "KELAS") %></span>
                                <span><%= Lang.t(request, "STUDENTS", "BILANGAN MURID") %></span>
                                <span><%= Lang.t(request, "CLASS TEACHER", "GURU YANG MENGENDALIKAN") %></span>
                            </div>

                            <div class="class-rows-wrap">
                                <% if (classList.isEmpty()) { %>
                                    <div class="class-row-item" style="grid-template-columns: 1fr;">
                                        <span class="class-age-sub"><%= Lang.t(request, "No class records found in the database.", "Tiada rekod kelas ditemui dalam pangkalan data.") %></span>
                                    </div>
                                <% } else {
                                    for (Object obj : classList) {
                                        HashMap cls = (HashMap) obj; %>
                                    <div class="class-row-item">
                                        <div>
                                            <div class="class-name-main"><%= escHtml((String) cls.get("className")) %></div>
                                            <div class="class-age-sub"><%= escHtml((String) cls.get("ageLabel")) %></div>
                                        </div>
                                        <div class="class-count-val"><%= cls.get("studentCount") %></div>
                                        <div class="teacher-chip">
                                            <span class="teacher-avatar"><%= escHtml((String) cls.get("initials")) %></span>
                                            <span class="teacher-chip-name"><%= escHtml((String) cls.get("teacherName")) %></span>
                                        </div>
                                    </div>
                                <%  }
                                   } %>
                            </div>

                            <div class="adm-panel-footnote">
                                <%= Lang.t(request, "Total:", "Jumlah") %> <%= totalStudents %> <%= Lang.t(request, "students.", "murid.") %> <%= Lang.count(request, unassignedTeachers, "registered teacher is", "registered teachers are", "guru berdaftar") %> <%= Lang.t(request, "not assigned to any class yet.", "belum ditugaskan ke mana-mana kelas.") %>
                            </div>
                        </div>

                        <!-- KANAN: LAPORAN BULANAN -->
                        <div class="adm-panel-card">
                            <div class="adm-panel-head" style="margin-bottom: 10px;">
                                <h2 class="adm-panel-title"><%= Lang.t(request, "Monthly report:", "Laporan bulanan") %> <%= escHtml(currentMonthTitle) %></h2>
                            </div>

                            <div class="cycle-progress-bar">
                                <div class="cycle-seg <%= classesCompleted > 0 ? "done" : "" %>"></div>
                                <div class="cycle-seg <%= classesInDraft > 0 ? "draft" : "" %>"></div>
                                <div class="cycle-seg"></div>
                            </div>

                            <div class="cycle-summary-text">
                                <%= Lang.count(request, classesCompleted, "class done", "classes done", "kelas siap") %>, <%= classesInDraft %> <%= Lang.t(request, "in draft", "dalam draf") %>, <%= classesNotStarted %> <%= Lang.t(request, "not started.", "belum bermula.") %>
                            </div>

                            <div class="cycle-steps-list">
                                <div class="cycle-step-row">
                                    <span class="step-num-circle active">1</span>
                                    <div>
                                        <div class="step-title"><%= Lang.t(request, "Weekly assessment", "Penilaian mingguan") %></div>
                                        <div class="step-desc"><%= Lang.t(request, "Week", "Minggu") %> <%= weekOfMonth %> <%= Lang.t(request, "of 4 in progress", "daripada 4 sedang berjalan") %></div>
                                    </div>
                                </div>

                                <div class="cycle-step-row">
                                    <span class="step-num-circle">2</span>
                                    <div>
                                        <div class="step-title"><%= Lang.t(request, "Teacher review", "Semakan guru") %></div>
                                        <div class="step-desc"><%= Lang.t(request, "Opens after Week 4", "Dibuka selepas Minggu 4") %></div>
                                    </div>
                                </div>

                                <div class="cycle-step-row">
                                    <span class="step-num-circle">3</span>
                                    <div>
                                        <div class="step-title"><%= Lang.t(request, "Admin approval", "Pengesahan Admin") %></div>
                                        <div class="step-desc"><%= Lang.t(request, "You approve each class", "Anda mengesahkan setiap kelas") %></div>
                                    </div>
                                </div>

                                <div class="cycle-step-row">
                                    <span class="step-num-circle">4</span>
                                    <div>
                                        <div class="step-title"><%= Lang.t(request, "Send to parents", "Hantar ke ibu bapa") %></div>
                                        <div class="step-desc"><%= Lang.t(request, "The report appears in the parent portal", "Laporan muncul pada portal ibu bapa") %></div>
                                    </div>
                                </div>
                            </div>

                            <span class="last-certified-pill"><%= Lang.t(request, "LAST APPROVED:", "DISAHKAN TERAKHIR:") %> <%= escHtml(lastCertifiedLabel) %></span>

                            <form action="${pageContext.request.contextPath}/adminDashboard" method="POST" style="margin: 0;">
                                <input type="hidden" name="action" value="certifyCycle">
                                <input type="hidden" name="cycleLabel" value="<%= today.toString().substring(0, 7) %>">
                                <button type="submit"
                                        class="btn-certify-cycle <%= canCertifyNow ? "ready" : "" %>"
                                        <%= canCertifyNow ? "" : "disabled" %>>
                                    <%= Lang.t(request, "Approve cycle:", "Sahkan kitaran") %> <%= escHtml(currentMonthTitle) %>
                                </button>
                            </form>

                            <div class="adm-panel-footnote" style="text-align: center; padding-top: 8px;">
                                <%= Lang.t(request, "Waiting for teacher review:", "Menunggu semakan guru:") %> <%= classesInDraft %> <%= Lang.t(request, "of", "daripada") %> <%= totalClasses %> <%= Lang.t(request, "classes.", "kelas.") %>
                            </div>
                        </div>
                    </section>

                    <!-- 4. BARIS BAWAH: RADAR PENGUASAAN 3 TERAS & AKTIVITI TERKINI -->
                    <section class="adm-bot-grid">
                        <!-- KIRI: RADAR PENGUASAAN 3 TERAS -->
                        <div class="adm-panel-card">
                            <div class="adm-panel-head" style="margin-bottom: 4px;">
                                <h2 class="adm-panel-title">
                                    <%= IconUtil.icon("Target", "icon-sm") %>
                                    <span><%= Lang.t(request, "3 core skills radar by class", "Radar penguasaan 3 teras mengikut kelas") %></span>
                                </h2>
                            </div>

                            <div>
                                <span class="adm-pill-tag" style="background: #FFFFFF;"><%= Lang.t(request, "WEEK 1", "MINGGU 1") %></span>
                            </div>

                            <div class="radar-legends">
                                <span class="radar-legend-pill target">--- <%= Lang.t(request, "Target for age 5 (Scale 4)", "Sasaran umur 5 tahun (Skala 4)") %></span>
                                <% for (Object obj : radarSeries) {
                                    HashMap sr = (HashMap) obj;
                                    String shape = (String) sr.get("shape");
                                    String sym = "▲";
                                    if ("circle".equals(shape)) sym = "●";
                                    else if ("square".equals(shape)) sym = "■";
                                %>
                                    <span class="radar-legend-pill">
                                        <span style="color: <%= sr.get("stroke") %>;"><%= sym %></span>
                                        <span><%= Lang.t(request, "Class", "Kelas") %> <%= escHtml((String) sr.get("shortName")) %></span>
                                    </span>
                                <% } %>
                            </div>

                            <!-- CARTA RADAR SEGI TIGA SVG -->
                            <div class="radar-svg-wrap">
                                <svg width="310" height="255" viewBox="0 0 300 255" aria-label="<%= Lang.t(request, "3 core skills radar", "Radar penguasaan 3 teras") %>">
                                    <% for (int lvl = 5; lvl >= 1; lvl--) {
                                        String p1 = radarPoint(lvl, -90);
                                        String p2 = radarPoint(lvl, 30);
                                        String p3 = radarPoint(lvl, 150);
                                        String bgGrid = (lvl % 2 == 1) ? "#F8FAFC" : "#FFFFFF";
                                    %>
                                        <polygon points="<%= p1 %> <%= p2 %> <%= p3 %>"
                                                 fill="<%= bgGrid %>" stroke="#CBD5E1" stroke-width="1.2" />
                                    <% } %>

                                    <line x1="150" y1="148" x2="<%= radarX(5, -90) %>" y2="<%= radarY(5, -90) %>" stroke="#CBD5E1" stroke-width="1.2" />
                                    <line x1="150" y1="148" x2="<%= radarX(5, 30) %>"  y2="<%= radarY(5, 30) %>"  stroke="#CBD5E1" stroke-width="1.2" />
                                    <line x1="150" y1="148" x2="<%= radarX(5, 150) %>" y2="<%= radarY(5, 150) %>" stroke="#CBD5E1" stroke-width="1.2" />

                                    <text x="154" y="<%= radarY(1, -90) + 3 %>" font-size="8" font-weight="700" fill="#64748B">1</text>
                                    <text x="154" y="<%= radarY(2, -90) + 3 %>" font-size="8" font-weight="700" fill="#64748B">2</text>
                                    <text x="154" y="<%= radarY(3, -90) + 3 %>" font-size="8" font-weight="700" fill="#64748B">3</text>
                                    <text x="154" y="<%= radarY(4, -90) + 3 %>" font-size="8" font-weight="700" fill="#64748B">4</text>

                                    <!-- Sasaran Skala 4 -->
                                    <polygon points="<%= radarPoint(4, -90) %> <%= radarPoint(4, 30) %> <%= radarPoint(4, 150) %>"
                                             fill="none" stroke="#F59E0B" stroke-width="2" stroke-dasharray="4 3" />

                                    <!-- Siri Setiap Kelas -->
                                    <% for (Object obj : radarSeries) {
                                        HashMap sr = (HashMap) obj;
                                        double rVal = (Double) sr.get("read");
                                        double wVal = (Double) sr.get("write");
                                        double cVal = (Double) sr.get("count");
                                        String stroke = (String) sr.get("stroke");
                                        String fill = (String) sr.get("fill");
                                        String pts = radarPoint(rVal, -90) + " " + radarPoint(wVal, 30) + " " + radarPoint(cVal, 150);
                                    %>
                                        <polygon points="<%= pts %>" fill="<%= fill %>" stroke="<%= stroke %>" stroke-width="2.2" />
                                        <circle cx="<%= radarX(rVal, -90) %>" cy="<%= radarY(rVal, -90) %>" r="3.5" fill="<%= stroke %>" stroke="#2D3436" stroke-width="1" />
                                        <circle cx="<%= radarX(wVal, 30) %>"  cy="<%= radarY(wVal, 30) %>"  r="3.5" fill="<%= stroke %>" stroke="#2D3436" stroke-width="1" />
                                        <circle cx="<%= radarX(cVal, 150) %>" cy="<%= radarY(cVal, 150) %>" r="3.5" fill="<%= stroke %>" stroke="#2D3436" stroke-width="1" />
                                    <% } %>

                                    <!-- Bucu 1: Membaca -->
                                    <text x="150" y="24" text-anchor="middle" font-size="11.5" font-weight="900" fill="#2D3436">1. <%= Lang.t(request, "Reading", "Membaca") %></text>
                                    <text x="150" y="38" text-anchor="middle" font-size="9.5" font-weight="800" fill="#6D28D9">
                                        <%= escHtml(String.join(" · ", readBreakdown)) %>
                                    </text>

                                    <!-- Bucu 3: Mengira -->
                                    <text x="58" y="218" text-anchor="middle" font-size="11.5" font-weight="900" fill="#2D3436">3. <%= Lang.t(request, "Counting", "Mengira") %></text>
                                    <text x="58" y="232" text-anchor="middle" font-size="9.5" font-weight="800" fill="#0F766E">
                                        <%= escHtml(String.join(" · ", countBreakdown)) %>
                                    </text>

                                    <!-- Bucu 2: Menulis -->
                                    <text x="242" y="218" text-anchor="middle" font-size="11.5" font-weight="900" fill="#2D3436">2. <%= Lang.t(request, "Writing", "Menulis") %></text>
                                    <text x="242" y="232" text-anchor="middle" font-size="9.5" font-weight="800" fill="#D97706">
                                        <%= escHtml(String.join(" · ", writeBreakdown)) %>
                                    </text>
                                </svg>
                            </div>

                            <div class="adm-panel-footnote">
                                <%= Lang.t(request, "Scale 1 to 5. Each class shows the average of students assessed in Week 1.", "Skala 1 hingga 5. Setiap kelas ialah purata murid yang telah dinilai pada Minggu 1.") %>
                            </div>
                        </div>

                        <!-- KANAN: AKTIVITI TERKINI -->
                        <div class="adm-panel-card">
                            <div class="adm-panel-head">
                                <h2 class="adm-panel-title"><%= Lang.t(request, "Recent activity", "Aktiviti terkini") %></h2>
                            </div>

                            <div class="activity-list">
                                <% for (Object obj : activityFeed) {
                                    String[] act = (String[]) obj; %>
                                    <div class="activity-row">
                                        <span class="activity-time"><%= escHtml(act[0]) %></span>
                                        <span class="activity-desc"><%= escHtml(act[1]) %></span>
                                    </div>
                                <% } %>
                            </div>
                        </div>
                    </section>

                </div>
            </div>
        </main>

    </div>

    <jsp:include page="icons.jsp" />
</body>
</html>