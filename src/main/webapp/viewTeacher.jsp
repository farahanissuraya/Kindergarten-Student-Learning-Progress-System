<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="bean.Class"%>
<%@ page import="bean.Teacher"%>
<%@ page import="util.IconUtil"%>

<%!
    // Elak aksara seperti " dan < merosakkan halaman
    private static String h(String s) {
        return s == null ? "" : s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }
%>
<%
    Teacher teacher = (Teacher) request.getAttribute("teacher");
    if (teacher == null) {
        response.sendRedirect(request.getContextPath() + "/TeacherServlet");
        return;
    }

    bean.Class assignedClass = (bean.Class) request.getAttribute("assignedClass");
    int studentCount = (request.getAttribute("studentCount") != null)
            ? (int) request.getAttribute("studentCount") : 0;
    String adminBadgeText = (String) request.getAttribute("adminBadgeText");
    if (adminBadgeText == null) adminBadgeText = "ADM-101 · Principal Ward";

    int tid = teacher.getTeacherID();
    String tName = (teacher.getTeacherName() != null) ? teacher.getTeacherName() : "-";
    String[] parts = tName.trim().split("\\s+");
    String initials = (parts.length == 1)
            ? parts[0].substring(0, Math.min(2, parts[0].length())).toUpperCase()
            : ("" + parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase();

    String staffCode = String.format("STF-%04d", teacher.getStaffID() != null ? teacher.getStaffID() : tid);
    String teacherCode = String.format("GR-%04d", tid);
    String email = (teacher.getTeacherEmail() != null) ? teacher.getTeacherEmail() : "-";
    String phone = (teacher.getTeacherPhoneNumber() != null && !teacher.getTeacherPhoneNumber().trim().isEmpty())
            ? teacher.getTeacherPhoneNumber() : "-";
    String ic = (teacher.getTeacherIC() != null && !teacher.getTeacherIC().isBlank())
            ? h(teacher.getTeacherIC()) : Lang.t(request, "Not recorded", "Tidak direkodkan");
    String address = (teacher.getTeacherAddress() != null && !teacher.getTeacherAddress().isBlank())
            ? h(teacher.getTeacherAddress()) : Lang.t(request, "Not recorded", "Tidak direkodkan");

    String msg = request.getParameter("msg");
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Teacher Profile", "Profil Guru") %> · <%= tName %> - Keedflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/teacherProfile.css?v=2">
</head>
<body>

<div class="app-layout">
    <aside class="app-sidebar-wrapper">
        <% request.setAttribute("activeTab", "teacher"); %>
        <jsp:include page="sidebar.jsp" />
    </aside>

    <main class="app-main-wrapper">
        <div class="app-header-wrapper">
            <jsp:include page="header.jsp" />
        </div>

        <div class="app-content-body">
            <div class="tp-page-container">

                <!-- PENGEPALA + GARIS PUTUS-PUTUS -->
                <div class="tp-top-bar">
                    <div>
                        <span class="tp-kicker-pill"><%= Lang.t(request, "TEACHER PROFILE", "PROFIL GURU") %></span>
                        <h1 class="tp-main-title"><%= tName %></h1>
                        <p class="tp-subtitle"><%= Lang.t(request, "Teacher details as registered in the system.", "Maklumat guru seperti yang didaftarkan dalam sistem.") %></p>
                    </div>

                    <a href="${pageContext.request.contextPath}/TeacherServlet" class="nb-pill-btn nb-btn-white">
                        <span>&larr; <%= Lang.t(request, "Back to teacher list", "Kembali ke senarai guru") %></span>
                    </a>
                </div>

                <!-- NOTIFIKASI -->
                <% if ("updated".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span><%= Lang.t(request, "The teacher profile changes have been saved.", "Perubahan maklumat profil guru telah berjaya disimpan.") %></span>
                    </div>
                <% } else if ("passReset".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span><%= Lang.t(request, "The password for this teacher has been reset.", "Kata laluan baharu bagi guru ini telah ditetapkan semula.") %></span>
                    </div>
                <% } %>

                <!-- KAD PROFIL UTAMA (HERO BANNER) -->
                <div class="tp-hero-card">
                    <div class="tp-hero-left">
                        <div class="tp-avatar-circle"><%= initials %></div>
                        <div>
                            <div class="tp-hero-name"><%= tName %></div>
                            <div class="tp-hero-meta"><%= staffCode %> · <%= email %></div>
                            <% if (assignedClass != null) { %>
                                <span class="tp-class-badge tp-badge-purple">
                                    <%= Lang.t(request, "TEACHING", "MENGENDALIKAN") %> <%= assignedClass.getClassName().toUpperCase() %>
                                </span>
                            <% } else { %>
                                <span class="tp-class-badge tp-badge-amber">
                                    <%= Lang.t(request, "NO CLASS ASSIGNED", "BELUM DITUGASKAN KELAS") %>
                                </span>
                            <% } %>
                        </div>
                    </div>

                    <div class="tp-hero-actions">
                        <a href="${pageContext.request.contextPath}/TeacherServlet?action=edit&id=<%= tid %>" class="nb-pill-btn nb-btn-yellow">
                            <%= IconUtil.icon("Pencil", "icon-xs") %>
                            <span>Edit</span>
                        </a>

                        <button type="button" class="nb-pill-btn nb-btn-white" onclick="openModal('resetPassModal')">
                            <%= IconUtil.icon("KeyRound", "icon-xs") %>
                            <span><%= Lang.t(request, "Reset password", "Tetapkan semula kata laluan") %></span>
                        </button>
                    </div>
                </div>

                <!-- GRID 2 LAJUR: MAKLUMAT PERIBADI & AKAUN + KELAS -->
                <div class="tp-content-grid">

                    <!-- LAJUR KIRI: MAKLUMAT PERIBADI -->
                    <div class="tp-card">
                        <h2 class="tp-card-title"><%= Lang.t(request, "Personal details", "Maklumat peribadi") %></h2>

                        <div class="tp-info-block">
                            <div class="tp-info-label">
                                <%= IconUtil.icon("User", "icon-xs") %> <%= Lang.t(request, "FULL NAME", "NAMA PENUH") %>
                            </div>
                            <div class="tp-info-value"><%= tName %></div>
                        </div>

                        <div class="tp-info-2col">
                            <div class="tp-info-block">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("CreditCard", "icon-xs") %> <%= Lang.t(request, "IC NUMBER", "NO. KAD PENGENALAN (IC)") %>
                                </div>
                                <div class="tp-info-value"><%= ic %></div>
                            </div>

                            <div class="tp-info-block">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("Phone", "icon-xs") %> <%= Lang.t(request, "PHONE NUMBER", "NO. TELEFON") %>
                                </div>
                                <div class="tp-info-value"><%= phone %></div>
                            </div>
                        </div>

                        <div class="tp-info-block">
                            <div class="tp-info-label">
                                <%= IconUtil.icon("Mail", "icon-xs") %> <%= Lang.t(request, "EMAIL ADDRESS", "ALAMAT EMEL") %>
                            </div>
                            <div class="tp-info-value"><%= email %></div>
                        </div>

                        <div class="tp-info-block" style="margin-bottom: 0;">
                            <div class="tp-info-label">
                                <%= IconUtil.icon("MapPin", "icon-xs") %> <%= Lang.t(request, "ADDRESS", "ALAMAT") %>
                            </div>
                            <div class="tp-info-value"><%= address %></div>
                        </div>
                    </div>

                    <!-- LAJUR KANAN: AKAUN & STAF + KELAS DIKENDALIKAN -->
                    <div class="tp-right-stack">

                        <!-- KAD AKAUN DAN STAF -->
                        <div class="tp-card">
                            <h2 class="tp-card-title"><%= Lang.t(request, "Account and staff", "Akaun dan staf") %></h2>

                            <div class="tp-info-2col">
                                <div class="tp-info-block">
                                    <div class="tp-info-label">
                                        <%= IconUtil.icon("BadgeCheck", "icon-xs") %> <%= Lang.t(request, "STAFF ID", "ID STAF") %>
                                    </div>
                                    <div class="tp-info-value"><%= staffCode %></div>
                                </div>

                                <div class="tp-info-block">
                                    <div class="tp-info-label">
                                        <%= IconUtil.icon("BadgeCheck", "icon-xs") %> <%= Lang.t(request, "TEACHER ID", "ID GURU") %>
                                    </div>
                                    <div class="tp-info-value"><%= teacherCode %></div>
                                </div>
                            </div>

                            <div class="tp-info-block">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("ShieldCheck", "icon-xs") %> <%= Lang.t(request, "REGISTERED BY", "DIDAFTARKAN OLEH") %>
                                </div>
                                <div class="tp-info-value"><%= adminBadgeText %></div>
                            </div>

                            <div class="tp-info-block" style="margin-bottom: 0;">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("Lock", "icon-xs") %> <%= Lang.t(request, "PASSWORD", "KATA LALUAN") %>
                                </div>
                                <div class="tp-info-muted">
                                    <%= Lang.t(request, "Hidden. Use Reset password to change it.", "Disembunyikan. Guna Tetapkan semula kata laluan untuk menukarnya.") %>
                                </div>
                            </div>
                        </div>

                        <!-- KAD KELAS DIKENDALIKAN -->
                        <div class="tp-card">
                            <h2 class="tp-card-title"><%= Lang.t(request, "Class", "Kelas dikendalikan") %></h2>

                            <% if (assignedClass != null) { %>
                                <div class="tp-class-box">
                                    <div>
                                        <div class="tp-class-name"><%= assignedClass.getClassName() %></div>
                                        <div class="tp-class-sub"><%= Lang.t(request, "Year", "Sesi") %> <%= assignedClass.getAcademicYear() %> · <%= Lang.count(request, studentCount, "student", "students", "murid") %></div>
                                    </div>
                                    <a href="${pageContext.request.contextPath}/StudentDirectoryServlet?classId=<%= assignedClass.getClassID() %>"
                                       class="nb-pill-btn nb-btn-white" style="padding: 7px 16px; font-size: 0.78rem;">
                                        <%= Lang.t(request, "View class", "Lihat kelas") %>
                                    </a>
                                </div>
                            <% } else { %>
                                <div class="tp-class-box" style="background-color: #FAF6F0;">
                                    <div class="tp-class-sub" style="margin: 0;"><%= Lang.t(request, "This teacher is not assigned to any class yet.", "Guru ini belum ditugaskan ke mana-mana kelas.") %></div>
                                </div>
                            <% } %>

                            <div class="tp-card-note">
                                <%= Lang.t(request, "Class teachers are changed on the Classes page.", "Penukaran guru kelas dibuat di halaman Kelas.") %>
                            </div>
                        </div>

                    </div>
                </div>

            </div>
        </div>
    </main>
</div>

<!-- MODAL: TETAPKAN SEMULA KATA LALUAN -->
<div class="nb-modal-overlay" id="resetPassModal" onclick="closeModalOnBackdrop(event, 'resetPassModal')">
    <div class="nb-modal-card" onclick="event.stopPropagation();">
        <div class="nb-modal-head">
            <h3><%= Lang.t(request, "Reset Password", "Tetapkan Semula Kata Laluan") %></h3>
            <button type="button" class="nb-modal-close" onclick="closeModal('resetPassModal')">&times;</button>
        </div>

        <form action="${pageContext.request.contextPath}/TeacherServlet" method="POST">
            <input type="hidden" name="action" value="resetPassword">
            <input type="hidden" name="teacherID" value="<%= tid %>">
            <input type="hidden" name="returnTo" value="view">

            <p style="font-size: 0.84rem; font-weight: 600; color: #475569; margin: 0 0 14px 0;">
                <%= Lang.t(request, "Enter a new password for", "Masukkan kata laluan baharu bagi") %> <strong style="color: #1E293B;"><%= tName %></strong>:
            </p>

            <div class="tp-form-group" style="margin-bottom: 0;">
                <label for="newPassword"><%= Lang.t(request, "New Password *", "Kata Laluan Baharu *") %></label>
                <input type="password" id="newPassword" name="newPassword" class="tp-pill-input" placeholder="<%= Lang.t(request, "Minimum 6 characters", "Minimum 6 aksara") %>" required>
            </div>

            <div class="nb-modal-footer">
                <button type="button" class="nb-pill-btn nb-btn-white" onclick="closeModal('resetPassModal')"><%= Lang.t(request, "Cancel", "Batal") %></button>
                <button type="submit" class="nb-pill-btn nb-btn-yellow"><%= Lang.t(request, "Save Password", "Simpan Kata Laluan") %></button>
            </div>
        </form>
    </div>
</div>

<script>
    function openModal(id) {
        document.getElementById(id).classList.add('show');
    }
    function closeModal(id) {
        document.getElementById(id).classList.remove('show');
    }
    function closeModalOnBackdrop(event, id) {
        if (event.target.id === id) closeModal(id);
    }
    document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
            closeModal('resetPassModal');
        }
    });
</script>

<jsp:include page="icons.jsp" />
</body>
</html>