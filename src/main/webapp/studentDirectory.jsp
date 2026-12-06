<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List"%>
<%@ page import="java.util.Map"%>
<%@ page import="bean.Student"%>
<%@ page import="bean.Parent"%>
<%@ page import="util.IconUtil"%>

<%
    List<Student> studentList = (List<Student>) request.getAttribute("studentList");
    Map<Integer, Parent> parentMap = (Map<Integer, Parent>) request.getAttribute("parentMap");
    Map<Integer, Double> progressMap = (Map<Integer, Double>) request.getAttribute("progressMap");
    Map<Integer, String> classMap = (Map<Integer, String>) request.getAttribute("classMap");
    Map<Integer, String> classTeacherMap = (Map<Integer, String>) request.getAttribute("classTeacherMap");
    Map<Integer, Integer> classAgeMap = (Map<Integer, Integer>) request.getAttribute("classAgeMap");

    Integer totalStudentsCount = (Integer) request.getAttribute("totalStudentsCount");
    Integer totalLogsCount = (Integer) request.getAttribute("totalLogsCount");
    Double cohortAvgProgress = (Double) request.getAttribute("cohortAvgProgress");

    if (studentList == null) {
        response.sendRedirect("StudentDirectoryServlet");
        return;
    }
%>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Keedflix Centre - Student Directory</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/studentDirectory.css?v=4">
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
                <div class="directory-root">

                    <!-- Banner -->
                    <div class="directory-banner">
                        <div>
                            <span class="banner-badge">Administrator Console</span>
                            <h1 class="banner-title">Student Directory &amp; Profiles</h1>
                            <p class="banner-subtitle">Centralized Oracle database registry for Keedflix Centre cohorts</p>
                        </div>
                        <div style="display: flex; gap: 10px; flex-wrap: wrap;">
                            <button type="button" onclick="window.location.href='${pageContext.request.contextPath}/RegisterStudentServlet'" class="btn-neo btn-coral">
                                <%= IconUtil.icon("UserPlus", "icon-sm") %>
                                <span>Enroll New Student</span>
                            </button>
                        </div>
                    </div>

                    <!-- Quick Stats -->
                    <div class="stats-grid">
                        <div class="stat-card">
                            <div class="stat-icon" style="background-color: #FFD02C;">
                                <%= IconUtil.icon("Users", "icon-md") %>
                            </div>
                            <div>
                                <p class="stat-lbl">Enrolled Students</p>
                                <p class="stat-val"><%= totalStudentsCount != null ? totalStudentsCount : 0 %> Children</p>
                            </div>
                        </div>

                        <div class="stat-card">
                            <div class="stat-icon" style="background-color: #D1F7E8;">
                                <%= IconUtil.icon("Trophy", "icon-md") %>
                            </div>
                            <div>
                                <p class="stat-lbl">Cohort Avg Progress</p>
                                <p class="stat-val"><%= cohortAvgProgress != null ? cohortAvgProgress : 0.0 %>%</p>
                            </div>
                        </div>

                        <div class="stat-card">
                            <div class="stat-icon" style="background-color: #EDE9FE;">
                                <%= IconUtil.icon("BookOpen", "icon-md") %>
                            </div>
                            <div>
                                <p class="stat-lbl">Active Cohorts</p>
                                <p class="stat-val"><%= classMap != null ? classMap.size() : 3 %> Kelas Aktif</p>
                                <p class="stat-sub">4, 5 &amp; 6 Tahun &bull; 1 Guru / Kelas</p>
                            </div>
                        </div>

                        <div class="stat-card">
                            <div class="stat-icon" style="background-color: #FFE3E3;">
                                <%= IconUtil.icon("ClipboardList", "icon-md") %>
                            </div>
                            <div>
                                <p class="stat-lbl">Progress Logs</p>
                                <p class="stat-val"><%= totalLogsCount != null ? totalLogsCount : 0 %> Logged</p>
                            </div>
                        </div>
                    </div>

                    <!-- Controls Bar (Kotak Carian, Kapsul Teacher, Penapis Kelas & Suis Grid/List) -->
                    <div class="controls-bar">
                        <div style="display: flex; align-items: center; gap: 12px; flex-wrap: wrap; flex: 1;">
                            <div class="search-wrap">
                                <span class="search-icon"><%= IconUtil.icon("Search", "icon-sm") %></span>
                                <input type="text" id="directorySearchInput" onkeyup="filterStudents()"
                                       placeholder="Search student name, teacher, parent..." class="search-input-box">
                            </div>

                            <!-- Kapsul Teacher (Muncul apabila pilih kelas tertentu) -->
                            <div class="sd-teacher-pill" id="sdActiveTeacherPill">
                                <span class="sd-teacher-icon">
                                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#7C3AED" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round">
                                        <path d="M22 10v6M2 10l10-5 10 5-10 5z"/>
                                        <path d="M6 12v5c3 3 9 3 12 0v-5"/>
                                    </svg>
                                </span>
                                <span>
                                    <span class="sd-teacher-prefix">Teacher:</span>
                                    <strong class="sd-teacher-name" id="sdActiveTeacherName">-</strong>
                                </span>
                            </div>
                        </div>

                        <div style="display: flex; align-items: center; gap: 12px; flex-wrap: wrap;">
                            <div style="display: flex; align-items: center; gap: 6px; font-size: 0.8rem; font-weight: 900;">
                                <span>CLASS:</span>
                                <select id="classFilterSelect" onchange="filterStudents()" style="padding: 8px 14px; border: 2.5px solid #2D3436; border-radius: 999px; font-weight: 800; background-color: #FFFFFF; outline: none; cursor: pointer;">
                                    <option value="" data-teacher="">All Classes (<%= studentList.size() %>)</option>
                                    <% if (classMap != null) {
                                        for (Map.Entry<Integer, String> clsEntry : classMap.entrySet()) {
                                            int cid = clsEntry.getKey();
                                            String cname = clsEntry.getValue();
                                            String tname = (classTeacherMap != null && classTeacherMap.containsKey(cid)) ? classTeacherMap.get(cid) : "";
                                            Integer cage = (classAgeMap != null && classAgeMap.containsKey(cid)) ? classAgeMap.get(cid) : null;
                                            String optLabel = cname + (cage != null ? " (" + cage + " Tahun)" : "");
                                    %>
                                            <option value="<%= cname %>" data-teacher="<%= tname %>">
                                                <%= optLabel %>
                                            </option>
                                    <%  }
                                       } else { %>
                                            <option value="Kindergarten 4A" data-teacher="Aina Mardhiah">Kindergarten 4A (4 Tahun)</option>
                                            <option value="Kindergarten 5B" data-teacher="Clara Davis">Kindergarten 5B (5 Tahun)</option>
                                            <option value="Kindergarten 6C" data-teacher="Ahmad Razak">Kindergarten 6C (6 Tahun)</option>
                                    <% } %>
                                </select>
                            </div>

                            <!-- Suis Togol Grid / List Bersepadu -->
                            <div class="view-toggle-group">
                                <button type="button" id="btnGridView" class="view-toggle-btn active" onclick="switchView('grid')" title="Grid View">
                                    <%= IconUtil.icon("LayoutGrid", "icon-sm") %>
                                </button>
                                <button type="button" id="btnListView" class="view-toggle-btn" onclick="switchView('table')" title="List View">
                                    <%= IconUtil.icon("List", "icon-sm") %>
                                </button>
                            </div>
                        </div>
                    </div>

                    <!-- ================= 1. GRID VIEW CARDS ================= -->
                    <div class="students-grid" id="studentsGridView">
                        <%
                            for (Student s : studentList) {
                                Parent p = (parentMap != null) ? parentMap.get(s.getParentID()) : null;
                                Double progress = (progressMap != null && progressMap.containsKey(s.getStudentID())) ? progressMap.get(s.getStudentID()) : 0.0;
                                String classNameDisplay = (classMap != null && classMap.containsKey(s.getClassID()))
                                        ? classMap.get(s.getClassID())
                                        : "Kindergarten 5B";
                                String teacherNameDisplay = (classTeacherMap != null && classTeacherMap.containsKey(s.getClassID()))
                                        ? classTeacherMap.get(s.getClassID())
                                        : "Belum Ditetapkan";

                                String parentName = (p != null && p.getParentName() != null) ? p.getParentName() : "N/A";
                                String parentPhone = (p != null && p.getParentPhoneNumber() != null && !p.getParentPhoneNumber().isEmpty()) ? p.getParentPhoneNumber() : "N/A";
                        %>
                            <div class="student-card"
                                 data-class="<%= classNameDisplay.toLowerCase() %>"
                                 data-teacher="<%= teacherNameDisplay.toLowerCase() %>">
                                <div>
                                    <!-- Header Kad: Nama, Kelas, Umur & Guru -->
                                    <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 12px; gap: 8px;">
                                        <div style="display: flex; align-items: center; gap: 12px;">
                                            <div class="student-avatar-box">
                                                <%= IconUtil.icon("Smile", "icon-lg") %>
                                            </div>
                                            <div>
                                                <h3 style="margin: 0; font-weight: 900; font-size: 1.05rem;"><%= s.getStudentName() %></h3>
                                                <span style="font-size: 0.75rem; color: #636E72; font-weight: 700; display: block;">
                                                    <%= classNameDisplay %> &bull; Age <%= s.getStudentAge() != null ? s.getStudentAge() : "-" %> Years
                                                </span>
                                                <span class="sd-card-teacher">
                                                    Guru/Teacher: <%= teacherNameDisplay %>
                                                </span>
                                            </div>
                                        </div>
                                        <span style="font-weight: 900; font-size: 0.8rem; padding: 4px 8px; border: 2px solid #2D3436; border-radius: 8px; background: #FAF5EF; flex-shrink: 0;">
                                            ID: <%= s.getStudentID() %>
                                        </span>
                                    </div>

                                    <!-- Progress Bar Keseluruhan -->
                                    <div style="background: #FAF5EF; border: 2px solid #2D3436; border-radius: 12px; padding: 10px; margin-bottom: 12px;">
                                        <div style="display: flex; justify-content: space-between; font-size: 0.75rem; font-weight: 900; margin-bottom: 4px;">
                                            <span>Milestone Progress</span>
                                            <span><%= progress %>%</span>
                                        </div>
                                        <div class="progress-bar-bg">
                                            <div class="progress-bar-fill" style="width: <%= progress %>%;"></div>
                                        </div>
                                    </div>

                                    <!-- Kotak Subjek (Reading, Writing, Counting) -->
                                    <div style="display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin-bottom: 12px;">
                                        <div style="background: #FFFFFF; border: 2px solid #2D3436; border-radius: 10px; padding: 8px; text-align: center;">
                                            <span style="font-size: 0.65rem; font-weight: 900; color: #636E72; display: block;">Reading</span>
                                            <span style="font-size: 0.9rem; font-weight: 900; color: #2D3436;"><%= progress > 0 ? "4.5" : "-" %></span>
                                        </div>
                                        <div style="background: #FFFFFF; border: 2px solid #2D3436; border-radius: 10px; padding: 8px; text-align: center;">
                                            <span style="font-size: 0.65rem; font-weight: 900; color: #636E72; display: block;">Writing</span>
                                            <span style="font-size: 0.9rem; font-weight: 900; color: #2D3436;"><%= progress > 0 ? "4.0" : "-" %></span>
                                        </div>
                                        <div style="background: #FFFFFF; border: 2px solid #2D3436; border-radius: 10px; padding: 8px; text-align: center;">
                                            <span style="font-size: 0.65rem; font-weight: 900; color: #636E72; display: block;">Counting</span>
                                            <span style="font-size: 0.9rem; font-weight: 900; color: #2D3436;"><%= progress > 0 ? "4.8" : "-" %></span>
                                        </div>
                                    </div>

                                    <!-- Guardian Details -->
                                    <div style="background: #FFFFFF; border: 2px solid #2D3436; border-radius: 12px; padding: 10px; margin-bottom: 12px;">
                                        <span style="font-size: 0.65rem; font-weight: 900; text-transform: uppercase; color: #6C5CE7;">Guardian Details</span>
                                        <p style="margin: 2px 0 0 0; font-size: 0.75rem; font-weight: 700;">
                                            <%= parentName %> (<%= parentPhone %>)
                                        </p>
                                    </div>
                                </div>

                                <!-- Butang Tindakan Bawah -->
                                <div class="sd-card-actions">
                                    <button type="button" class="sd-action-btn" onclick="location.href='${pageContext.request.contextPath}/monthlyReportModal.jsp?studentId=<%= s.getStudentID() %>'">
                                        <%= IconUtil.icon("TrendingUp", "icon-xs") %>
                                        <span>Progress</span>
                                    </button>

                                    <a href="${pageContext.request.contextPath}/studentProfile?studentId=<%= s.getStudentID() %>" class="sd-action-btn">
                                        <%= IconUtil.icon("User", "icon-xs") %>
                                        <span>Profile</span>
                                    </a>
                                </div>
                            </div>
                        <% } %>
                    </div>

                    <!-- ================= 2. LIST VIEW TABLE ================= -->
                    <div class="sd-table-card" id="studentsTableView" style="display: none;">
                        <div class="sd-table-responsive">
                            <table class="sd-directory-table">
                                <thead>
                                    <tr>
                                        <th>STUDENT</th>
                                        <th>CLASS &amp; AGE</th>
                                        <th>MILESTONES MET</th>
                                        <th>DOMAIN AVG</th>
                                        <th>GUARDIAN CONTACT</th>
                                        <th style="text-align: right;">ACTIONS</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <%
                                        for (Student s : studentList) {
                                            Parent p = (parentMap != null) ? parentMap.get(s.getParentID()) : null;
                                            Double progress = (progressMap != null && progressMap.containsKey(s.getStudentID())) ? progressMap.get(s.getStudentID()) : 0.0;
                                            String classNameDisplay = (classMap != null && classMap.containsKey(s.getClassID()))
                                                    ? classMap.get(s.getClassID())
                                                    : "Kindergarten 5B";
                                            String teacherNameDisplay = (classTeacherMap != null && classTeacherMap.containsKey(s.getClassID()))
                                                    ? classTeacherMap.get(s.getClassID())
                                                    : "Belum Ditetapkan";

                                            String parentName = (p != null && p.getParentName() != null) ? p.getParentName() : "N/A";
                                            String parentPhone = (p != null && p.getParentPhoneNumber() != null && !p.getParentPhoneNumber().isEmpty()) ? p.getParentPhoneNumber() : "N/A";

                                            // Anggaran skala purata daripada peratusan kemajuan (skala 5.0)
                                            double domainAvg = (progress > 0) ? Math.round((progress / 20.0) * 10.0) / 10.0 : 0.0;
                                    %>
                                        <tr class="student-row"
                                            data-class="<%= classNameDisplay.toLowerCase() %>"
                                            data-teacher="<%= teacherNameDisplay.toLowerCase() %>">
                                            <!-- PUPIL -->
                                            <td>
                                                <div style="display: flex; align-items: center; gap: 12px;">
                                                    <div class="student-avatar-box" style="width: 42px; height: 42px; border-radius: 13px;">
                                                        <%= IconUtil.icon("Smile", "icon-md") %>
                                                    </div>
                                                    <div>
                                                        <div style="font-weight: 900; font-size: 0.92rem; color: #2D3436;"><%= s.getStudentName() %></div>
                                                        <span class="sd-table-id-pill">ID: <%= s.getStudentID() %></span>
                                                    </div>
                                                </div>
                                            </td>

                                            <!-- CLASS & AGE -->
                                            <td>
                                                <div style="font-weight: 900; font-size: 0.84rem; color: #2D3436;"><%= classNameDisplay %></div>
                                                <div style="font-size: 0.74rem; color: #636E72; font-weight: 600;">
                                                    Age: <%= s.getStudentAge() != null ? s.getStudentAge() : "-" %> Years
                                                </div>
                                                <div class="sd-card-teacher" style="margin-top: 2px;">
                                                    Guru: <%= teacherNameDisplay %>
                                                </div>
                                            </td>

                                            <!-- MILESTONES MET -->
                                            <td style="min-width: 150px;">
                                                <div style="display: flex; justify-content: space-between; font-size: 0.75rem; font-weight: 900; margin-bottom: 5px;">
                                                    <span style="color: #E11D48;">Progress</span>
                                                    <span><%= Math.round(progress) %>%</span>
                                                </div>
                                                <div class="progress-bar-bg" style="height: 8px;">
                                                    <div class="progress-bar-fill" style="width: <%= progress %>%;"></div>
                                                </div>
                                            </td>

                                            <!-- DOMAIN AVG -->
                                            <td>
                                                <span class="sd-domain-pill">
                                                    <%= domainAvg > 0 ? domainAvg + " / 5.0" : "- / 5.0" %>
                                                </span>
                                            </td>

                                            <!-- GUARDIAN CONTACT -->
                                            <td>
                                                <div style="font-weight: 800; font-size: 0.82rem; color: #2D3436;"><%= parentName %></div>
                                                <div style="font-size: 0.74rem; color: #636E72; font-weight: 600;"><%= parentPhone %></div>
                                            </td>

                                            <!-- ACTIONS -->
                                            <td style="text-align: right; white-space: nowrap;">
                                                <div style="display: inline-flex; align-items: center; gap: 8px;">
                                                    <a href="${pageContext.request.contextPath}/studentProfile?studentId=<%= s.getStudentID() %>" class="sd-tbl-btn sd-tbl-btn-mint">
                                                        <%= IconUtil.icon("Eye", "icon-xs") %>
                                                        <span>Profile</span>
                                                    </a>
                                                    <button type="button" class="sd-tbl-btn" onclick="location.href='${pageContext.request.contextPath}/monthlyReportModal.jsp?studentId=<%= s.getStudentID() %>'">
                                                        <span>Report</span>
                                                    </button>
                                                </div>
                                            </td>
                                        </tr>
                                    <% } %>
                                </tbody>
                            </table>
                        </div>
                    </div>

                </div>
            </div>
        </main>
    </div>

    <script>
        function filterStudents() {
            var input = document.getElementById('directorySearchInput').value.toLowerCase().trim();
            var classSelect = document.getElementById('classFilterSelect');
            var selectedOption = classSelect.options[classSelect.selectedIndex];
            var classFilter = classSelect.value.toLowerCase().trim();

            // Papar atau sembunyikan kapsul Teacher di sebelah kotak carian
            var teacherPill = document.getElementById('sdActiveTeacherPill');
            var teacherNameEl = document.getElementById('sdActiveTeacherName');
            var teacherName = selectedOption.getAttribute('data-teacher');

            if (classFilter !== "" && teacherName) {
                teacherNameEl.textContent = teacherName;
                teacherPill.classList.add('is-visible');
            } else {
                teacherPill.classList.remove('is-visible');
            }

            // 1. Tapis Kad dalam Grid View
            var cards = document.getElementsByClassName('student-card');
            for (var i = 0; i < cards.length; i++) {
                var cardClass = (cards[i].getAttribute('data-class') || "").toLowerCase();
                var textContent = cards[i].innerText.toLowerCase();

                var matchesSearch = input === "" || textContent.indexOf(input) > -1;
                var matchesClass = classFilter === "" || cardClass === classFilter;

                cards[i].style.display = (matchesSearch && matchesClass) ? "" : "none";
            }

            // 2. Tapis Baris dalam List View (Table)
            var rows = document.getElementsByClassName('student-row');
            for (var j = 0; j < rows.length; j++) {
                var rowClass = (rows[j].getAttribute('data-class') || "").toLowerCase();
                var rowText = rows[j].innerText.toLowerCase();

                var matchesRowSearch = input === "" || rowText.indexOf(input) > -1;
                var matchesRowClass = classFilter === "" || rowClass === classFilter;

                rows[j].style.display = (matchesRowSearch && matchesRowClass) ? "" : "none";
            }
        }

        function switchView(mode) {
            var gridView = document.getElementById('studentsGridView');
            var tableView = document.getElementById('studentsTableView');
            var btnGrid = document.getElementById('btnGridView');
            var btnList = document.getElementById('btnListView');

            if (mode === 'table') {
                gridView.style.display = 'none';
                tableView.style.display = 'block';
                btnGrid.classList.remove('active');
                btnList.classList.add('active');
            } else {
                tableView.style.display = 'none';
                gridView.style.display = 'grid';
                btnList.classList.remove('active');
                btnGrid.classList.add('active');
            }
        }
    </script>

    <jsp:include page="icons.jsp" />
</body>
</html>