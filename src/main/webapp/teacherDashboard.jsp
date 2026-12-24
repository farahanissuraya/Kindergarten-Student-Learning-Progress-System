<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="util.IconUtil"%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Keedflix - <%= Lang.t(request, "Teacher Platform", "Portal Guru") %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/teacherDashboard.css?v=2">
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

                <!-- TEACHER DASHBOARD POPULATED -->
                <div class="teacher-platform-root" id="teacher-platform-root">

                    <!-- 1. Teacher Banner -->
                    <div class="banner-card">
                        <div class="banner-left">
                            <div class="icon-box-yellow">
                                <%= IconUtil.icon("GraduationCap", "icon-lg") %>
                            </div>
                            <div>
                                <div class="banner-title-group">
                                    <h1 class="banner-title"><%= Lang.t(request, "Keedflix Educator & Teacher Platform", "Portal Pendidik & Guru Keedflix") %></h1>
                                </div>
                                <p class="banner-subtitle">
                                    <%= Lang.t(request, "Logged in as:", "Log masuk sebagai:") %> <strong>${teacherName}</strong> (${teacherTitle}) • <%= Lang.t(request, "Class:", "Kelas:") %> ${className}
                                </p>
                            </div>
                        </div>
                    </div>

                    <!-- 2. Metrics Grid -->
                    <div class="metrics-grid">
                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Active Students", "Murid Aktif") %></span>
                                <div class="metric-icon-box bg-amber">
                                    <%= IconUtil.icon("Users", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${students.size()}</p>
                            <p class="metric-sub"><%= Lang.t(request, "", "Murid ") %>${className}<%= Lang.t(request, " students under supervision", " di bawah seliaan") %></p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Learning Domains", "Bidang Pembelajaran") %></span>
                                <div class="metric-icon-box bg-purple">
                                    <%= IconUtil.icon("BookOpen", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value"><%= Lang.t(request, "3 Areas", "3 Bidang") %></p>
                            <p class="metric-sub"><%= Lang.t(request, "Reading, Writing & Counting tracked", "Membaca, Menulis & Mengira") %></p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Logged Observations", "Rekod Pemerhatian") %></span>
                                <div class="metric-icon-box bg-emerald">
                                    <%= IconUtil.icon("Camera", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${totalObservations}</p>
                            <p class="metric-sub"><%= Lang.t(request, "Photo evidence & pedagogical notes", "Bukti gambar & catatan guru") %></p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Milestones Achieved", "Pencapaian Diraih") %></span>
                                <div class="metric-icon-box bg-rose">
                                    <%= IconUtil.icon("Award", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${totalMilestones}</p>
                            <p class="metric-sub"><%= Lang.t(request, "Certified developmental milestones", "Pencapaian perkembangan yang disahkan") %></p>
                        </div>
                    </div>

                    <!-- 3. Student Selector Dropdown -->
                    <div class="dropdown-container">
                        <button type="button" class="dropdown-btn" id="dropdownBtn" onclick="toggleDropdown()">
                            <div style="display: flex; align-items: center; gap: 16px;">
                                <span style="background: #FFD02C; border: 2px solid #2D3436; border-radius: 50%; width: 42px; height: 42px; display: flex; justify-content: center; align-items: center;">
                                    <%= IconUtil.icon("Smile", "icon-md") %>
                                </span>
                                <div>
                                    <div style="display: flex; gap: 8px; align-items: center; flex-wrap: wrap;">
                                        <span style="font-size: 1.2rem; font-weight: 900; color: #2D3436;">${currentStudent.name}</span>
                                        <span style="font-size: 10px; font-weight: 800; background: #F3E8FF; color: #6B21A8; padding: 2px 8px; border-radius: 10px; border: 1px solid #D8B4FE;">${currentStudent.className}</span>
                                    </div>
                                    <span style="font-size: 12px; color: #636E72; font-weight: 600;"><%= Lang.t(request, "Age:", "Umur:") %> ${currentStudent.age} • <%= Lang.t(request, "Active Student Evaluation", "Penilaian murid aktif") %></span>
                                </div>
                            </div>
                            <div style="display: flex; align-items: center; gap: 8px;">
                                <span style="font-size: 12px; font-weight: 900; background: #FFD02C; padding: 4px 12px; border-radius: 999px; border: 1.5px solid #2D3436;"><%= Lang.t(request, "Switch Student", "Tukar Murid") %></span>
                                <%= IconUtil.icon("ChevronDown", "icon-md") %>
                            </div>
                        </button>

                        <div class="dropdown-menu" id="dropdownMenu">
                            <p style="font-size: 11px; font-weight: 900; color: #636E72; text-transform: uppercase; margin: 0 0 10px 0;"><%= Lang.t(request, "Select Student in Classroom Roster", "Pilih murid dalam senarai kelas") %></p>

                            <c:forEach var="st" items="${students}">
                                <a href="${pageContext.request.contextPath}/teacherDashboard?studentId=${st.id}" class="student-option ${st.id == currentStudent.id ? 'selected' : ''}">
                                    <div style="display: flex; align-items: center; gap: 12px;">
                                        <span style="background: #FFF; border: 2px solid #2D3436; border-radius: 50%; width: 36px; height: 36px; display: flex; justify-content: center; align-items: center;">
                                            <%= IconUtil.icon("User", "icon-sm") %>
                                        </span>
                                        <div>
                                            <p style="font-size: 14px; font-weight: 900; margin: 0; color: #2D3436;">${st.name}</p>
                                            <p style="font-size: 11px; color: #636E72; margin: 0;">${st.className} • <%= Lang.t(request, "Age:", "Umur:") %> ${st.age}</p>
                                        </div>
                                    </div>
                                    <c:if test="${st.id == currentStudent.id}">
                                        <div style="background: #2D3436; color: white; width: 24px; height: 24px; border-radius: 50%; display: flex; align-items: center; justify-content: center;">
                                            <%= IconUtil.icon("Check", "icon-xs") %>
                                        </div>
                                    </c:if>
                                </a>
                            </c:forEach>

                            <button type="button" class="enroll-btn" onclick="window.location.href='${pageContext.request.contextPath}/RegisterStudentServlet'">
                                <%= IconUtil.icon("UserPlus", "icon-sm") %>
                                <span><%= Lang.t(request, "Enroll Another Child to Class", "Daftar Murid Baharu ke Kelas") %></span>
                            </button>
                        </div>
                    </div>

                    <!-- 4. Pedagogical Charts Row -->
                    <div class="charts-row" style="align-items: stretch;">
                        <div style="width: 100%; height: 460px;">
                            <iframe src="${pageContext.request.contextPath}/RadarChartServlet?studentId=${currentStudent.id}"
                                    width="100%" height="100%" frameborder="0" scrolling="no" title="<%= Lang.t(request, "Radar Chart", "Carta Radar") %>">
                            </iframe>
                        </div>
                        <div style="width: 100%; height: 460px;">
                            <iframe src="${pageContext.request.contextPath}/TrendChartServlet?studentId=${currentStudent.id}"
                                    width="100%" height="100%" frameborder="0" scrolling="no" title="<%= Lang.t(request, "Trend Chart", "Carta Trend") %>">
                            </iframe>
                        </div>
                    </div>

                </div>

            </div>
        </main>
    </div>

    <!-- SCRIPT FOR DROPDOWN -->
    <script>
        function toggleDropdown() {
            const menu = document.getElementById('dropdownMenu');
            if (menu) {
                menu.classList.toggle('show');
            }
        }

        window.onclick = function(event) {
            if (!event.target.closest('.dropdown-container')) {
                const dropdowns = document.getElementsByClassName("dropdown-menu");
                for (let i = 0; i < dropdowns.length; i++) {
                    const openDropdown = dropdowns[i];
                    if (openDropdown.classList.contains('show')) {
                        openDropdown.classList.remove('show');
                    }
                }
            }
        }
    </script>

    <jsp:include page="icons.jsp" />
</body>
</html>