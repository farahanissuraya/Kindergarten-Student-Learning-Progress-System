<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="java.util.List"%>
<%@ page import="java.util.Map"%>
<%@ page import="bean.Class"%>
<%@ page import="bean.Teacher"%>
<%@ page import="util.IconUtil"%>

<%
    List<Teacher> teacherList = (List<Teacher>) request.getAttribute("teacherList");
    Map<Integer, bean.Class> teacherClassMap = (Map<Integer, bean.Class>) request.getAttribute("teacherClassMap");

    if (teacherList == null) {
        response.sendRedirect(request.getContextPath() + "/TeacherServlet");
        return;
    }

    int assignedCount = (request.getAttribute("assignedCount") != null)
            ? (int) request.getAttribute("assignedCount") : 0;
    int unassignedCount = (request.getAttribute("unassignedCount") != null)
            ? (int) request.getAttribute("unassignedCount") : 0;

    String msg = request.getParameter("msg");
    String err = request.getParameter("error");

    // Guru yang gagal dipadam: cari nama dan kelasnya untuk mesej ralat
    String errId = request.getParameter("id");
    String errTeacher = "";
    String errClass = "";
    for (Teacher et : teacherList) {
        if (String.valueOf(et.getTeacherID()).equals(errId)) {
            errTeacher = et.getTeacherName();
            if (teacherClassMap != null && teacherClassMap.get(et.getTeacherID()) != null) {
                errClass = teacherClassMap.get(et.getTeacherID()).getClassName();
            }
        }
    }
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Teacher Management", "Pengurusan Guru") %> - Keedflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/teacher.css?v=7">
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
            <div class="teacher-page-container">

                <!-- BAHAGIAN ATAS: TAJUK & BUTANG DAFTAR GURU -->
                <div class="teacher-top-header">
                    <div>
                        <div class="teacher-kicker"><%= Lang.t(request, "TEACHER MANAGEMENT", "PENGURUSAN GURU") %></div>
                        <h1 class="teacher-main-title"><%= Lang.t(request, "Teachers", "Guru") %></h1>
                        <p class="teacher-subtitle"><%= Lang.t(request, "Registered teachers, their classes and actions.", "Guru yang didaftar, kelas yang dikendalikan dan tindakan.") %></p>
                    </div>

                    <a href="${pageContext.request.contextPath}/TeacherServlet?action=register" class="nb-pill-btn nb-btn-coral">
                        <%= IconUtil.icon("UserPlus", "icon-sm") %>
                        <span><%= Lang.t(request, "Register Teacher", "Daftar Guru") %></span>
                    </a>
                </div>

                <!-- NOTIFIKASI STATUS -->
                <% if ("registered".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span><%= Lang.t(request, "The new teacher account has been registered.", "Akaun guru baharu berjaya didaftarkan ke dalam pangkalan data.") %></span>
                    </div>
                <% } else if ("updated".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span><%= Lang.t(request, "Teacher details updated.", "Maklumat guru berjaya dikemaskini.") %></span>
                    </div>
                <% } else if ("deleted".equals(msg)) { %>
                    <div class="nb-alert-banner nb-alert-success">
                        <%= IconUtil.icon("CheckCircle2", "icon-sm") %>
                        <span><%= Lang.t(request, "The teacher record has been deleted.", "Rekod guru telah dipadam daripada sistem.") %></span>
                    </div>
                <% } else if (err != null) { %>
                    <div class="nb-alert-banner nb-alert-error">
                        <%= IconUtil.icon("AlertTriangle", "icon-sm") %>
                        <span>
                        <% if ("hasClass".equals(err) && !errClass.isEmpty()) { %>
                            <strong><%= errTeacher %></strong> <%= Lang.t(request, "cannot be deleted because they are still the class teacher of", "tidak boleh dipadam kerana masih guru kelas") %> <strong><%= errClass %></strong>.
                            <%= Lang.t(request, "Please give the class another teacher first on the", "Sila tukar guru kelas itu dahulu di") %> <a href="${pageContext.request.contextPath}/ClassServlet" style="color: inherit;"><%= Lang.t(request, "Classes page", "halaman Kelas") %></a>.
                        <% } else if ("hasRecords".equals(err) && !errTeacher.isEmpty()) { %>
                            <strong><%= errTeacher %></strong> <%= Lang.t(request, "cannot be deleted because they have progress records, news or messages. Deleting the teacher would lose the students’ history.", "tidak boleh dipadam kerana ada rekod perkembangan, berita atau mesej. Memadam guru ini akan menghilangkan sejarah murid.") %>
                        <% } else { %>
                            <%= Lang.t(request, "The action could not be completed. Please check the details and try again.", "Operasi tidak dapat dilengkapkan. Sila semak maklumat dan cuba lagi.") %>
                        <% } %>
                        </span>
                    </div>
                <% } %>

                <!-- KAD UTAMA: SENARAI GURU -->
                <div class="teacher-list-card">
                    <div class="teacher-card-header">
                        <h2 class="teacher-card-title"><%= Lang.t(request, "Teacher list", "Senarai guru") %></h2>
                        <span class="teacher-count-badge"><%= Lang.count(request, teacherList.size(), "TEACHER", "TEACHERS", "GURU") %></span>
                    </div>

                    <% if (teacherList.isEmpty()) { %>
                        <div style="padding: 28px; text-align: center; border: 2px dashed #CBD5E1; border-radius: 16px; color: #64748B; font-weight: 700;">
                            <%= Lang.t(request, "No teacher records found.", "Tiada rekod guru ditemui dalam jadual TEACHER.") %>
                        </div>
                    <% } else { %>
                        <div class="teacher-grid-head">
                            <div><%= Lang.t(request, "TEACHER", "GURU") %></div>
                            <div><%= Lang.t(request, "STAFF ID", "ID STAF") %></div>
                            <div><%= Lang.t(request, "EMAIL", "EMEL") %></div>
                            <div><%= Lang.t(request, "PHONE NO.", "NO. TELEFON") %></div>
                            <div><%= Lang.t(request, "CLASS", "KELAS DIKENDALIKAN") %></div>
                            <div><%= Lang.t(request, "ACTIONS", "TINDAKAN") %></div>
                        </div>

                        <div class="teacher-rows-stack">
                            <% for (Teacher t : teacherList) {
                                int tid = t.getTeacherID();
                                String tName = (t.getTeacherName() != null) ? t.getTeacherName() : "-";
                                String[] parts = tName.trim().split("\\s+");
                                String initials = (parts.length == 1)
                                        ? parts[0].substring(0, Math.min(2, parts[0].length())).toUpperCase()
                                        : ("" + parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase();

                                String staffCode = String.format("STF-%04d", tid);
                                String email = (t.getTeacherEmail() != null) ? t.getTeacherEmail() : "-";
                                String phone = (t.getTeacherPhoneNumber() != null && !t.getTeacherPhoneNumber().trim().isEmpty())
                                        ? t.getTeacherPhoneNumber() : "-";

                                bean.Class assignedClass = (teacherClassMap != null) ? teacherClassMap.get(tid) : null;
                                boolean hasClass = (assignedClass != null);
                            %>
                                <div class="teacher-row-item">
                                    <div class="teacher-profile-cell">
                                        <span class="teacher-initials-circle"><%= initials %></span>
                                        <span class="teacher-name-text"><%= tName %></span>
                                    </div>

                                    <div class="staff-id-text"><%= staffCode %></div>
                                    <div class="teacher-email-text"><%= email %></div>
                                    <div class="teacher-phone-text"><%= phone %></div>

                                    <div>
                                        <% if (hasClass) { %>
                                            <span class="class-status-pill class-pill-assigned">
                                                <%= assignedClass.getClassName() %>
                                            </span>
                                        <% } else { %>
                                            <span class="class-status-pill class-pill-unassigned">
                                                <%= Lang.t(request, "NOT ASSIGNED", "BELUM DITUGASKAN") %>
                                            </span>
                                        <% } %>
                                    </div>

                                    <!-- Lajur Tindakan: Lihat profil | Edit | Padam -->
                                    <div class="row-actions-inline">
                                        <a href="${pageContext.request.contextPath}/TeacherServlet?action=view&id=<%= tid %>"
                                           class="row-action-pill"><%= Lang.t(request, "View profile", "Lihat profil") %></a>

                                        <a href="${pageContext.request.contextPath}/TeacherServlet?action=edit&id=<%= tid %>"
                                           class="row-action-pill">Edit</a>

                                        <button type="button"
                                                class="row-action-pill row-action-danger"
                                                onclick="openDeleteModal('<%= tid %>', '<%= tName.replace("'", "\\'") %>', '<%= staffCode %>')"
                                                title="<%= Lang.t(request, "Delete teacher", "Padam guru") %>">
                                            <%= Lang.t(request, "Delete", "Padam") %>
                                        </button>
                                    </div>
                                </div>
                            <% } %>
                        </div>
                    <% } %>

                    <div class="teacher-card-footer-note">
                        <strong><%= Lang.count(request, assignedCount, "teacher", "teachers", "guru") %></strong> <%= Lang.t(request, "with a class,", "mengendalikan kelas,") %>
                        <strong><%= unassignedCount %> <%= Lang.t(request, "not assigned", "belum ditugaskan") %></strong>.
                        <%= Lang.t(request, "Teachers are assigned and changed on the Classes page. IC number and address are shown in the teacher profile.", "Penugasan dan pertukaran guru dibuat di halaman Kelas. No. IC dan alamat dipaparkan pada profil guru.") %>
                    </div>
                </div>

            </div>
        </div>
    </main>
</div>

<!-- MODAL PENGESAHAN PADAM GURU -->
<div class="nb-modal-overlay" id="deleteTeacherModal" onclick="closeModalOnBackdrop(event, 'deleteTeacherModal')">
    <div class="nb-modal-card" onclick="event.stopPropagation();">
        <div class="nb-modal-head">
            <h3><%= Lang.t(request, "Confirm Teacher Deletion", "Sahkan Pemadaman Guru") %></h3>
            <button type="button" class="nb-modal-close" onclick="closeModal('deleteTeacherModal')">&times;</button>
        </div>

        <p style="font-size: 0.86rem; font-weight: 600; color: #334155; line-height: 1.5; margin: 0 0 16px 0;">
            <%= Lang.t(request, "Are you sure you want to delete the record of", "Adakah anda pasti mahu memadam rekod") %> <strong id="delTeacherLabel" style="color: #1E293B;"></strong>?
            <%= Lang.t(request, "A teacher who still has a class cannot be deleted. This action cannot be undone.", "Guru yang masih ada kelas tidak boleh dipadam. Tindakan ini tidak boleh dibatalkan.") %>
        </p>

        <form action="${pageContext.request.contextPath}/TeacherServlet" method="POST">
            <input type="hidden" name="action" value="deleteTeacher">
            <input type="hidden" id="delTeacherID" name="teacherID" value="">

            <div class="nb-modal-footer">
                <button type="button" class="nb-pill-btn nb-btn-white" onclick="closeModal('deleteTeacherModal')"><%= Lang.t(request, "Cancel", "Batal") %></button>
                <button type="submit" class="nb-pill-btn nb-btn-coral"><%= Lang.t(request, "Yes, Delete Teacher", "Ya, Padam Guru") %></button>
            </div>
        </form>
    </div>
</div>

<script>
    function openDeleteModal(tid, name, staffCode) {
        document.getElementById('delTeacherID').value = tid;
        document.getElementById('delTeacherLabel').textContent = name + ' (' + staffCode + ')';
        document.getElementById('deleteTeacherModal').classList.add('show');
    }

    function closeModal(modalId) {
        document.getElementById(modalId).classList.remove('show');
    }

    function closeModalOnBackdrop(event, modalId) {
        if (event.target.id === modalId) {
            closeModal(modalId);
        }
    }

    document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
            closeModal('deleteTeacherModal');
        }
    });
</script>

<jsp:include page="icons.jsp" />
</body>
</html>