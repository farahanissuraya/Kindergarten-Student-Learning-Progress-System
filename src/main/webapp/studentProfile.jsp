<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="java.util.List"%>
<%@ page import="bean.LearningProgress"%>
<%@ page import="bean.Parent"%>
<%@ page import="bean.Student"%>
<%@ page import="util.IconUtil"%>

<%!
    // Teks selamat untuk HTML. Kosong dipaparkan sebagai "-"
    private static String h(String s) {
        if (s == null || s.isBlank()) return "-";
        return s.trim().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    private static String score(int rating) {
        return rating > 0 ? rating + "/5" : "-";
    }
%>
<%
    Student student = (Student) request.getAttribute("student");
    if (student == null) {
        response.sendRedirect(request.getContextPath() + "/StudentDirectoryServlet");
        return;
    }

    Parent parent = (Parent) request.getAttribute("parent");
    if (parent == null) parent = new Parent();
    List<LearningProgress> records = (List<LearningProgress>) request.getAttribute("records");
    double avgProgress = (Double) request.getAttribute("avgProgress");
    double[] domainAvg = (double[]) request.getAttribute("domainAvg");

    int sid = student.getStudentID();
    String sName = h(student.getStudentName());
    String[] parts = (student.getStudentName() != null ? student.getStudentName().trim() : "-").split("\\s+");
    String initials = (parts.length == 1)
            ? parts[0].substring(0, Math.min(2, parts[0].length())).toUpperCase()
            : ("" + parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase();

    int age = (student.getStudentAge() != null) ? student.getStudentAge() : 0;
    String ageText = (age > 0) ? age + Lang.t(request, " years old", " tahun") : "-";

    String gender = h(student.getStudentGender());
    if ("Boy".equalsIgnoreCase(gender) || "Male".equalsIgnoreCase(gender)) gender = Lang.t(request, "Boy", "Lelaki");
    else if ("Girl".equalsIgnoreCase(gender) || "Female".equalsIgnoreCase(gender)) gender = Lang.t(request, "Girl", "Perempuan");

    String className = (String) request.getAttribute("className");
    Integer academicYear = (Integer) request.getAttribute("academicYear");
    String classTeacher = (String) request.getAttribute("classTeacher");

    // Sasaran skala mengikut umur: 4 tahun = 3, 5 tahun = 4, 6 tahun = 5
    int target = (age > 0 && age <= 4) ? 3 : (age >= 6) ? 5 : 4;
    String[] domainNames = {
        Lang.t(request, "Reading", "Membaca"),
        Lang.t(request, "Writing", "Menulis"),
        Lang.t(request, "Counting", "Mengira")
    };
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Student Profile", "Profil Murid") %> · <%= sName %> - Keedflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/teacherProfile.css?v=3">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/studentProfile.css?v=2">
</head>
<body>

<div class="app-layout">
    <aside class="app-sidebar-wrapper">
        <jsp:include page="sidebar.jsp" />
    </aside>

    <main class="app-main-wrapper">
        <div class="app-header-wrapper">
            <jsp:include page="header.jsp" />
        </div>

        <div class="app-content-body">
            <div class="tp-page-container">

                <!-- PENGEPALA -->
                <div class="tp-top-bar">
                    <div>
                        <span class="tp-kicker-pill"><%= Lang.t(request, "STUDENT PROFILE", "PROFIL MURID") %></span>
                        <h1 class="tp-main-title"><%= sName %></h1>
                        <p class="tp-subtitle"><%= Lang.t(request, "Student, guardian and learning progress details.", "Maklumat murid, penjaga dan perkembangan pembelajaran.") %></p>
                    </div>

                    <a href="${pageContext.request.contextPath}/StudentDirectoryServlet" class="nb-pill-btn nb-btn-white">
                        <span>&larr; <%= Lang.t(request, "Back to student directory", "Kembali ke direktori murid") %></span>
                    </a>
                </div>

                <% if ("updated".equals(request.getParameter("msg"))) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span><%= Lang.t(request, "The student profile has been updated.", "Profil murid berjaya dikemas kini.") %></span>
                    </div>
                <% } %>

                <!-- KAD UTAMA -->
                <div class="tp-hero-card">
                    <div class="tp-hero-left">
                        <div class="tp-avatar-circle sp-avatar"><%= h(initials) %></div>
                        <div>
                            <div class="tp-hero-name"><%= sName %></div>
                            <div class="tp-hero-meta"><%= Lang.t(request, "Student ID", "ID murid") %>: <%= sid %> · <%= ageText %></div>
                            <% if (className != null) { %>
                                <span class="tp-class-badge tp-badge-purple"><%= h(className).toUpperCase() %></span>
                            <% } else { %>
                                <span class="tp-class-badge tp-badge-amber"><%= Lang.t(request, "NO CLASS ASSIGNED", "BELUM ADA KELAS") %></span>
                            <% } %>
                        </div>
                    </div>

                    <div class="tp-hero-actions">
                        <% if (Boolean.TRUE.equals(request.getAttribute("isAdmin"))) { %>
                            <a href="${pageContext.request.contextPath}/studentProfile?action=edit&amp;studentId=<%= sid %>" class="nb-pill-btn nb-btn-white">
                                <%= IconUtil.icon("Edit2", "icon-xs") %>
                                <span>Edit</span>
                            </a>
                        <% } %>
                        <a href="${pageContext.request.contextPath}/monthlyReportModal.jsp?studentId=<%= sid %>" class="nb-pill-btn nb-btn-yellow">
                            <%= IconUtil.icon("TrendingUp", "icon-xs") %>
                            <span><%= Lang.t(request, "Monthly report", "Laporan bulanan") %></span>
                        </a>
                    </div>
                </div>

                <div class="tp-content-grid">

                    <!-- MAKLUMAT MURID -->
                    <div class="tp-card">
                        <h2 class="tp-card-title"><%= Lang.t(request, "Student details", "Maklumat murid") %></h2>

                        <div class="tp-info-block">
                            <div class="tp-info-label"><%= IconUtil.icon("User", "icon-xs") %> <%= Lang.t(request, "FULL NAME", "NAMA PENUH") %></div>
                            <div class="tp-info-value"><%= sName %></div>
                        </div>

                        <div class="tp-info-2col">
                            <div class="tp-info-block">
                                <div class="tp-info-label"><%= IconUtil.icon("FileBadge", "icon-xs") %> <%= Lang.t(request, "IC NUMBER", "NO. KAD PENGENALAN") %></div>
                                <div class="tp-info-value"><%= h(student.getStudentIC()) %></div>
                            </div>
                            <div class="tp-info-block">
                                <div class="tp-info-label"><%= IconUtil.icon("Smile", "icon-xs") %> <%= Lang.t(request, "GENDER", "JANTINA") %></div>
                                <div class="tp-info-value"><%= gender %></div>
                            </div>
                            <div class="tp-info-block">
                                <div class="tp-info-label"><%= IconUtil.icon("Calendar", "icon-xs") %> <%= Lang.t(request, "AGE", "UMUR") %></div>
                                <div class="tp-info-value"><%= ageText %></div>
                            </div>
                            <div class="tp-info-block">
                                <div class="tp-info-label"><%= IconUtil.icon("BookOpen", "icon-xs") %> <%= Lang.t(request, "CLASS", "KELAS") %></div>
                                <div class="tp-info-value"><%= h(className) %><%= academicYear != null ? " (" + academicYear + ")" : "" %></div>
                            </div>
                        </div>

                        <div class="tp-info-block" style="margin-bottom: 0;">
                            <div class="tp-info-label"><%= IconUtil.icon("GraduationCap", "icon-xs") %> <%= Lang.t(request, "CLASS TEACHER", "GURU KELAS") %></div>
                            <div class="tp-info-value"><%= h(classTeacher) %></div>
                        </div>
                    </div>

                    <!-- MAKLUMAT PENJAGA -->
                    <div class="tp-card">
                        <h2 class="tp-card-title"><%= Lang.t(request, "Guardian details", "Maklumat penjaga") %></h2>

                        <div class="tp-info-block">
                            <div class="tp-info-label"><%= IconUtil.icon("Users", "icon-xs") %> <%= Lang.t(request, "NAME", "NAMA") %></div>
                            <div class="tp-info-value"><%= h(parent.getParentName()) %></div>
                        </div>
                        <div class="tp-info-block">
                            <div class="tp-info-label"><%= IconUtil.icon("Phone", "icon-xs") %> <%= Lang.t(request, "PHONE NUMBER", "NO. TELEFON") %></div>
                            <div class="tp-info-value"><%= h(parent.getParentPhoneNumber()) %></div>
                        </div>
                        <div class="tp-info-block">
                            <div class="tp-info-label"><%= IconUtil.icon("Mail", "icon-xs") %> <%= Lang.t(request, "EMAIL ADDRESS", "ALAMAT EMEL") %></div>
                            <div class="tp-info-value"><%= h(parent.getParentEmail()) %></div>
                        </div>
                        <div class="tp-info-block" style="margin-bottom: 0;">
                            <div class="tp-info-label"><%= IconUtil.icon("MapPin", "icon-xs") %> <%= Lang.t(request, "ADDRESS", "ALAMAT") %></div>
                            <div class="tp-info-value"><%= h(parent.getParentAddress()) %></div>
                        </div>
                    </div>
                </div>

                <!-- PERKEMBANGAN -->
                <div class="tp-card sp-progress-card">
                    <h2 class="tp-card-title"><%= Lang.t(request, "Learning progress", "Perkembangan pembelajaran") %></h2>

                    <% if (records == null || records.isEmpty()) { %>
                        <div class="tp-info-muted"><%= Lang.t(request, "No assessment has been recorded for this student yet.", "Belum ada penilaian direkodkan untuk murid ini.") %></div>
                    <% } else { %>
                        <div class="sp-overall">
                            <span class="sp-overall-num"><%= avgProgress %>%</span>
                            <div class="sp-bar"><div class="sp-bar-fill" style="width: <%= avgProgress %>%;"></div></div>
                        </div>

                        <div class="sp-domains">
                            <% for (int i = 0; i < 3; i++) {
                                   double d = domainAvg[i];
                                   boolean below = d < target; %>
                                <div class="sp-domain">
                                    <div class="sp-domain-top">
                                        <span><%= domainNames[i] %></span>
                                        <strong><%= d > 0 ? String.format(java.util.Locale.US, "%.1f", d) + "/5" : "-" %></strong>
                                    </div>
                                    <div class="sp-bar"><div class="sp-bar-fill <%= below ? "sp-below" : "" %>" style="width: <%= d * 20 %>%;"></div></div>
                                    <div class="sp-domain-note">
                                        <%= d <= 0 ? Lang.t(request, "Not assessed yet", "Belum dinilai")
                                            : below ? Lang.t(request, "Below target", "Bawah sasaran") : Lang.t(request, "Target reached", "Capai sasaran") %>
                                        (<%= Lang.t(request, "target", "sasaran") %> <%= target %>)
                                    </div>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>

                <!-- REKOD TERKINI -->
                <% if (records != null && !records.isEmpty()) { %>
                    <div class="tp-card sp-progress-card">
                        <h2 class="tp-card-title"><%= Lang.t(request, "Latest records", "Rekod terkini") %></h2>
                        <div class="sp-table-wrap">
                            <table class="sp-table">
                                <thead>
                                    <tr>
                                        <th><%= Lang.t(request, "DATE", "TARIKH") %></th>
                                        <th><%= Lang.t(request, "READING", "MEMBACA") %></th>
                                        <th><%= Lang.t(request, "WRITING", "MENULIS") %></th>
                                        <th><%= Lang.t(request, "COUNTING", "MENGIRA") %></th>
                                        <th><%= Lang.t(request, "AVERAGE", "PURATA") %></th>
                                        <th></th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% for (LearningProgress r : records.subList(0, Math.min(5, records.size()))) { %>
                                        <tr>
                                            <td><%= h(r.getProgressDate()) %></td>
                                            <td><%= score(r.getReadingRating()) %></td>
                                            <td><%= score(r.getWritingRating()) %></td>
                                            <td><%= score(r.getCountingRating()) %></td>
                                            <td><%= Math.round(r.getProgressPercentage()) %>%</td>
                                            <td style="text-align: right;">
                                                <a href="${pageContext.request.contextPath}/reportDetail?studentId=<%= sid %>&amp;reportDate=<%= h(r.getProgressDate()) %>" class="nb-pill-btn nb-btn-white"><%= Lang.t(request, "View", "Lihat") %></a>
                                            </td>
                                        </tr>
                                    <% } %>
                                </tbody>
                            </table>
                        </div>
                        <div class="tp-card-note"><%= Lang.t(request, "Showing the latest 5 records at most.", "Memaparkan paling banyak 5 rekod terkini.") %></div>
                    </div>
                <% } %>

            </div>
        </div>
    </main>
</div>

<jsp:include page="icons.jsp" />
</body>
</html>
