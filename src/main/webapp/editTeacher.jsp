<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="bean.Teacher"%>
<%@ page import="util.IconUtil"%>

<%
    Teacher teacher = (Teacher) request.getAttribute("teacher");
    if (teacher == null) {
        response.sendRedirect(request.getContextPath() + "/TeacherServlet");
        return;
    }

    String adminBadgeText = (String) request.getAttribute("adminBadgeText");
    if (adminBadgeText == null) adminBadgeText = "ADM-101 · Principal Ward";

    int tid = teacher.getTeacherID();
    String tName = (teacher.getTeacherName() != null) ? teacher.getTeacherName() : "";
    String email = (teacher.getTeacherEmail() != null) ? teacher.getTeacherEmail() : "";
    String phone = (teacher.getTeacherPhoneNumber() != null) ? teacher.getTeacherPhoneNumber() : "";
    String staffCode = String.format("STF-%04d", tid);
    String teacherCode = String.format("GR-%04d", tid);

    String msg = request.getParameter("msg");
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Edit Guru · <%= tName %> - Keedsflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/teacherProfile.css?v=1">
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
            <div class="tp-edit-container">

                <!-- PENGEPALA + GARIS PUTUS-PUTUS -->
                <div class="tp-top-bar">
                    <div>
                        <span class="tp-kicker-pill">UBAH MAKLUMAT GURU</span>
                        <h1 class="tp-main-title">Edit Guru</h1>
                    </div>

                    <a href="${pageContext.request.contextPath}/TeacherServlet?action=view&id=<%= tid %>" class="nb-pill-btn nb-btn-white">
                        <span>&larr; Kembali ke profil</span>
                    </a>
                </div>

                <% if ("passReset".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span>Kata laluan baharu bagi guru ini telah ditetapkan semula.</span>
                    </div>
                <% } %>

                <!-- KAD UTAMA BORANG EDIT GURU -->
                <div class="tp-edit-card">
                    <div class="tp-edit-head">
                        <div class="tp-edit-title-row">
                            <%= IconUtil.icon("Users", "icon-sm") %>
                            <h2><%= tName %></h2>
                        </div>
                        <span class="tp-staff-right"><%= staffCode %></span>
                    </div>
                    <p class="tp-edit-sub">Ubah maklumat yang perlu. Medan yang diubah ditandakan sebelum anda simpan.</p>

                    <form action="${pageContext.request.contextPath}/TeacherServlet" method="POST">
                        <input type="hidden" name="action" value="updateTeacher">
                        <input type="hidden" name="teacherID" value="<%= tid %>">

                        <!-- NAMA PENUH -->
                        <div class="tp-form-group">
                            <label for="teacherName">
                                <%= IconUtil.icon("User", "icon-xs") %> Nama penuh
                                <span class="tp-changed-tag" id="tagName" style="display: none;">DIUBAH</span>
                            </label>
                            <input type="text" id="teacherName" name="teacherName" class="tp-pill-input"
                                   value="<%= tName %>" data-orig="<%= tName %>" oninput="trackChanges()" required>
                            <div class="tp-orig-hint" id="origName" style="display: none;">Asal: <%= tName %></div>
                        </div>

                        <!-- NO. KAD PENGENALAN (IC) & NO. TELEFON -->
                        <div class="tp-grid-2">
                            <div class="tp-form-group">
                                <label for="teacherIC">
                                    <%= IconUtil.icon("CreditCard", "icon-xs") %> No. kad pengenalan (IC)
                                    <span class="tp-changed-tag" id="tagIC" style="display: none;">DIUBAH</span>
                                </label>
                                <input type="text" id="teacherIC" name="teacherIC" class="tp-pill-input"
                                       placeholder="cth. 880315-14-5236" data-orig="" oninput="trackChanges()">
                            </div>

                            <div class="tp-form-group">
                                <label for="teacherPhoneNumber">
                                    <%= IconUtil.icon("Phone", "icon-xs") %> No. telefon
                                    <span class="tp-changed-tag" id="tagPhone" style="display: none;">DIUBAH</span>
                                </label>
                                <input type="text" id="teacherPhoneNumber" name="teacherPhoneNumber" class="tp-pill-input"
                                       value="<%= phone %>" data-orig="<%= phone %>" oninput="trackChanges()" required>
                                <div class="tp-orig-hint" id="origPhone" style="display: none;">Asal: <%= phone %></div>
                            </div>
                        </div>

                        <!-- ALAMAT EMEL & ID STAF -->
                        <div class="tp-grid-2">
                            <div class="tp-form-group">
                                <label for="teacherEmail">
                                    <%= IconUtil.icon("Mail", "icon-xs") %> Alamat emel
                                    <span class="tp-changed-tag" id="tagEmail" style="display: none;">DIUBAH</span>
                                </label>
                                <input type="email" id="teacherEmail" name="teacherEmail" class="tp-pill-input"
                                       value="<%= email %>" data-orig="<%= email %>" oninput="trackChanges()" required>
                                <div class="tp-orig-hint" id="origEmail" style="display: none;">Asal: <%= email %></div>
                            </div>

                            <div class="tp-form-group">
                                <label for="staffCode">
                                    <%= IconUtil.icon("BadgeCheck", "icon-xs") %> ID staf
                                </label>
                                <input type="text" id="staffCode" class="tp-pill-input" value="<%= staffCode %>" readonly>
                            </div>
                        </div>

                        <!-- ALAMAT -->
                        <div class="tp-form-group">
                            <label for="teacherAddress">
                                <%= IconUtil.icon("MapPin", "icon-xs") %> Alamat
                                <span class="tp-changed-tag" id="tagAddress" style="display: none;">DIUBAH</span>
                            </label>
                            <input type="text" id="teacherAddress" name="teacherAddress" class="tp-pill-input"
                                   placeholder="cth. No. 21, Jalan Kenanga, Taman Seri Murni" data-orig="" oninput="trackChanges()">
                        </div>

                        <!-- KOTAK KATA LALUAN -->
                        <div class="tp-pass-box">
                            <div>
                                <div class="tp-pass-title">Kata laluan</div>
                                <div class="tp-pass-sub">Tidak dipaparkan. Guru akan diminta menukar semasa log masuk seterusnya.</div>
                            </div>

                            <button type="button" class="nb-pill-btn nb-btn-white" style="padding: 8px 16px; font-size: 0.78rem;"
                                    onclick="openModal('resetPassModal')">
                                <%= IconUtil.icon("KeyRound", "icon-xs") %>
                                <span>Tetapkan semula kata laluan</span>
                            </button>
                        </div>

                        <!-- KOTAK PUTUS-PUTUS: DIJANA OLEH SISTEM -->
                        <div class="tp-system-box">
                            <div class="tp-system-kicker">DIJANA OLEH SISTEM</div>
                            <div class="tp-grid-2">
                                <div>
                                    <div class="tp-sys-label">
                                        <%= IconUtil.icon("BadgeCheck", "icon-xs") %> ID guru
                                    </div>
                                    <div class="tp-sys-readonly"><%= teacherCode %></div>
                                </div>
                                <div>
                                    <div class="tp-sys-label">
                                        <%= IconUtil.icon("ShieldCheck", "icon-xs") %> Didaftarkan oleh (ID admin)
                                    </div>
                                    <div class="tp-sys-readonly"><%= adminBadgeText %></div>
                                </div>
                            </div>
                        </div>

                        <!-- KAKI BORANG: LENCANA PERUBAHAN + PADAM + BATAL + SIMPAN PERUBAHAN -->
                        <div class="tp-edit-footer">
                            <div style="display: flex; align-items: center; gap: 10px; flex-wrap: wrap;">
                                <span class="tp-unsaved-pill" id="unsavedCounter">0 PERUBAHAN BELUM DISIMPAN</span>
                                <button type="button" class="nb-pill-btn nb-btn-coral" style="padding: 8px 16px; font-size: 0.78rem;"
                                        onclick="openModal('deleteTeacherModal')">
                                    <%= IconUtil.icon("Trash2", "icon-xs") %>
                                    <span>Padam guru</span>
                                </button>
                            </div>

                            <div style="display: flex; align-items: center; gap: 10px;">
                                <a href="${pageContext.request.contextPath}/TeacherServlet?action=view&id=<%= tid %>"
                                   class="nb-pill-btn nb-btn-white">Batal</a>
                                <button type="submit" id="btnSaveEdit" class="nb-pill-btn nb-btn-yellow" disabled>
                                    <span>Simpan perubahan &#10003;</span>
                                </button>
                            </div>
                        </div>
                    </form>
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
            <input type="hidden" name="returnTo" value="edit">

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

<!-- MODAL: PENGESAHAN PADAM GURU -->
<div class="nb-modal-overlay" id="deleteTeacherModal" onclick="closeModalOnBackdrop(event, 'deleteTeacherModal')">
    <div class="nb-modal-card" onclick="event.stopPropagation();">
        <div class="nb-modal-head">
            <h3>Sahkan Pemadaman Guru</h3>
            <button type="button" class="nb-modal-close" onclick="closeModal('deleteTeacherModal')">&times;</button>
        </div>

        <p style="font-size: 0.86rem; font-weight: 600; color: #334155; line-height: 1.5; margin: 0 0 16px 0;">
            Adakah anda pasti mahu memadam rekod <strong style="color: #1E293B;"><%= tName %> (<%= staffCode %>)</strong>?
            Tindakan ini akan menyahpautkan kelas yang dikendalikan dan memadam akaun guru secara kekal.
        </p>

        <form action="${pageContext.request.contextPath}/TeacherServlet" method="POST">
            <input type="hidden" name="action" value="deleteTeacher">
            <input type="hidden" name="teacherID" value="<%= tid %>">

            <div class="nb-modal-footer">
                <button type="button" class="nb-pill-btn nb-btn-white" onclick="closeModal('deleteTeacherModal')">Batal</button>
                <button type="submit" class="nb-pill-btn nb-btn-coral">Ya, Padam Guru</button>
            </div>
        </form>
    </div>
</div>

<script>
    function trackChanges() {
        const fields = [
            { inputId: 'teacherName', tagId: 'tagName', origId: 'origName' },
            { inputId: 'teacherIC', tagId: 'tagIC', origId: null },
            { inputId: 'teacherPhoneNumber', tagId: 'tagPhone', origId: 'origPhone' },
            { inputId: 'teacherEmail', tagId: 'tagEmail', origId: 'origEmail' },
            { inputId: 'teacherAddress', tagId: 'tagAddress', origId: null }
        ];

        let changedCount = 0;

        fields.forEach(f => {
            const inp = document.getElementById(f.inputId);
            const tag = document.getElementById(f.tagId);
            const origHint = f.origId ? document.getElementById(f.origId) : null;
            const origVal = inp.getAttribute('data-orig') || '';
            const curVal = inp.value.trim();

            if (curVal !== origVal) {
                changedCount++;
                inp.classList.add('is-modified');
                if (tag) tag.style.display = 'inline-block';
                if (origHint) origHint.style.display = 'block';
            } else {
                inp.classList.remove('is-modified');
                if (tag) tag.style.display = 'none';
                if (origHint) origHint.style.display = 'none';
            }
        });

        const counter = document.getElementById('unsavedCounter');
        const btnSave = document.getElementById('btnSaveEdit');

        counter.textContent = changedCount + ' PERUBAHAN BELUM DISIMPAN';
        if (changedCount > 0) {
            counter.classList.add('has-changes');
            btnSave.disabled = false;
        } else {
            counter.classList.remove('has-changes');
            btnSave.disabled = true;
        }
    }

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
            closeModal('deleteTeacherModal');
        }
    });
</script>

<jsp:include page="icons.jsp" />
</body>
</html>