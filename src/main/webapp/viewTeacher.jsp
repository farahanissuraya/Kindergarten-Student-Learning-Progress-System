<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="bean.Class"%>
<%@ page import="bean.Teacher"%>
<%@ page import="util.IconUtil"%>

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

    String staffCode = String.format("STF-%04d", tid);
    String teacherCode = String.format("GR-%04d", tid);
    String email = (teacher.getTeacherEmail() != null) ? teacher.getTeacherEmail() : "-";
    String phone = (teacher.getTeacherPhoneNumber() != null && !teacher.getTeacherPhoneNumber().trim().isEmpty())
            ? teacher.getTeacherPhoneNumber() : "-";

    String msg = request.getParameter("msg");
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Profil Guru · <%= tName %> - Keedsflix Centre</title>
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
                        <span class="tp-kicker-pill">PROFIL GURU</span>
                        <h1 class="tp-main-title"><%= tName %></h1>
                        <p class="tp-subtitle">Maklumat guru seperti yang didaftarkan dalam sistem.</p>
                    </div>

                    <a href="${pageContext.request.contextPath}/TeacherServlet" class="nb-pill-btn nb-btn-white">
                        <span>&larr; Kembali ke senarai guru</span>
                    </a>
                </div>

                <!-- NOTIFIKASI -->
                <% if ("updated".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span>Perubahan maklumat profil guru telah berjaya disimpan.</span>
                    </div>
                <% } else if ("passReset".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span>Kata laluan baharu bagi guru ini telah ditetapkan semula.</span>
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
                                    MENGENDALIKAN <%= assignedClass.getClassName().toUpperCase() %>
                                </span>
                            <% } else { %>
                                <span class="tp-class-badge tp-badge-amber">
                                    BELUM DITUGASKAN KELAS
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
                            <span>Tetapkan semula kata laluan</span>
                        </button>
                    </div>
                </div>

                <!-- GRID 2 LAJUR: MAKLUMAT PERIBADI & AKAUN + KELAS -->
                <div class="tp-content-grid">

                    <!-- LAJUR KIRI: MAKLUMAT PERIBADI -->
                    <div class="tp-card">
                        <h2 class="tp-card-title">Maklumat peribadi</h2>

                        <div class="tp-info-block">
                            <div class="tp-info-label">
                                <%= IconUtil.icon("User", "icon-xs") %> NAMA PENUH
                            </div>
                            <div class="tp-info-value"><%= tName %></div>
                        </div>

                        <div class="tp-info-2col">
                            <div class="tp-info-block">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("CreditCard", "icon-xs") %> NO. KAD PENGENALAN (IC)
                                </div>
                                <div class="tp-info-value">Tidak direkodkan</div>
                            </div>

                            <div class="tp-info-block">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("Phone", "icon-xs") %> NO. TELEFON
                                </div>
                                <div class="tp-info-value"><%= phone %></div>
                            </div>
                        </div>

                        <div class="tp-info-block">
                            <div class="tp-info-label">
                                <%= IconUtil.icon("Mail", "icon-xs") %> ALAMAT EMEL
                            </div>
                            <div class="tp-info-value"><%= email %></div>
                        </div>

                        <div class="tp-info-block" style="margin-bottom: 0;">
                            <div class="tp-info-label">
                                <%= IconUtil.icon("MapPin", "icon-xs") %> ALAMAT
                            </div>
                            <div class="tp-info-value">Tidak direkodkan</div>
                        </div>
                    </div>

                    <!-- LAJUR KANAN: AKAUN & STAF + KELAS DIKENDALIKAN -->
                    <div class="tp-right-stack">

                        <!-- KAD AKAUN DAN STAF -->
                        <div class="tp-card">
                            <h2 class="tp-card-title">Akaun dan staf</h2>

                            <div class="tp-info-2col">
                                <div class="tp-info-block">
                                    <div class="tp-info-label">
                                        <%= IconUtil.icon("BadgeCheck", "icon-xs") %> ID STAF
                                    </div>
                                    <div class="tp-info-value"><%= staffCode %></div>
                                </div>

                                <div class="tp-info-block">
                                    <div class="tp-info-label">
                                        <%= IconUtil.icon("BadgeCheck", "icon-xs") %> ID GURU
                                    </div>
                                    <div class="tp-info-value"><%= teacherCode %></div>
                                </div>
                            </div>

                            <div class="tp-info-block">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("ShieldCheck", "icon-xs") %> DIDAFTARKAN OLEH
                                </div>
                                <div class="tp-info-value"><%= adminBadgeText %></div>
                            </div>

                            <div class="tp-info-block" style="margin-bottom: 0;">
                                <div class="tp-info-label">
                                    <%= IconUtil.icon("Lock", "icon-xs") %> KATA LALUAN
                                </div>
                                <div class="tp-info-muted">
                                    Disembunyikan. Guna Tetapkan semula kata laluan untuk menukarnya.
                                </div>
                            </div>
                        </div>

                        <!-- KAD KELAS DIKENDALIKAN -->
                        <div class="tp-card">
                            <h2 class="tp-card-title">Kelas dikendalikan</h2>

                            <% if (assignedClass != null) { %>
                                <div class="tp-class-box">
                                    <div>
                                        <div class="tp-class-name"><%= assignedClass.getClassName() %></div>
                                        <div class="tp-class-sub">Sesi <%= assignedClass.getAcademicYear() %> · <%= studentCount %> murid</div>
                                    </div>
                                    <a href="${pageContext.request.contextPath}/StudentDirectoryServlet?classId=<%= assignedClass.getClassID() %>"
                                       class="nb-pill-btn nb-btn-white" style="padding: 7px 16px; font-size: 0.78rem;">
                                        Lihat kelas
                                    </a>
                                </div>
                            <% } else { %>
                                <div class="tp-class-box" style="background-color: #FAF6F0;">
                                    <div class="tp-class-sub" style="margin: 0;">Guru ini belum ditugaskan ke mana-mana kelas.</div>
                                </div>
                            <% } %>

                            <div class="tp-card-note">
                                Penukaran guru kelas dibuat di halaman Kelas.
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
            <h3>Tetapkan Semula Kata Laluan</h3>
            <button type="button" class="nb-modal-close" onclick="closeModal('resetPassModal')">&times;</button>
        </div>

        <form action="${pageContext.request.contextPath}/TeacherServlet" method="POST">
            <input type="hidden" name="action" value="resetPassword">
            <input type="hidden" name="teacherID" value="<%= tid %>">
            <input type="hidden" name="returnTo" value="view">

            <p style="font-size: 0.84rem; font-weight: 600; color: #475569; margin: 0 0 14px 0;">
                Masukkan kata laluan baharu bagi <strong style="color: #1E293B;"><%= tName %></strong>:
            </p>

            <div class="tp-form-group" style="margin-bottom: 0;">
                <label for="newPassword">Kata Laluan Baharu *</label>
                <input type="password" id="newPassword" name="newPassword" class="tp-pill-input" placeholder="Minimum 6 aksara" required>
            </div>

            <div class="nb-modal-footer">
                <button type="button" class="nb-pill-btn nb-btn-white" onclick="closeModal('resetPassModal')">Batal</button>
                <button type="submit" class="nb-pill-btn nb-btn-yellow">Simpan Kata Laluan</button>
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