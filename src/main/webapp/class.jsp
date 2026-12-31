<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="java.util.*"%>
<%@ page import="bean.Teacher"%>
<%@ page import="util.IconUtil"%>
<%@ page import="dao.ClassDAO"%>
<%!
    private String esc(Object o) {
        if (o == null) return "";
        return o.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }

    /** "Clara Davis" -> "CD", "Daisy" -> "D" */
    private String initials(String name) {
        if (name == null || name.trim().isEmpty()) return "?";
        String[] parts = name.trim().split("\\s+");
        String s = parts[0].substring(0, 1);
        if (parts.length > 1) s += parts[1].substring(0, 1);
        return s.toUpperCase();
    }

    /** Umur ikut nama kelas (sama seperti Papan Pemuka admin). */
    private String ageLabel(jakarta.servlet.http.HttpServletRequest request, String className) {
        String age = "5";
        if (className != null && className.contains("4")) age = "4";
        if (className != null && className.contains("6")) age = "6";
        return age + Lang.t(request, " years old", " tahun");
    }

    /** "Kindergarten 5B" -> "5B" */
    private String shortName(String className) {
        if (className == null) return "";
        return className.trim().replaceFirst("(?i)^kindergarten\\s+", "");
    }

    private static final String[] BULAN = {"Jan", "Feb", "Mac", "Apr", "Mei", "Jun", "Jul", "Ogo", "Sep", "Okt", "Nov", "Dis"};

    /** 2026-01-05 -> "5 Jan 2026" */
    private String tarikh(java.util.Date d) {
        if (d == null) return "-";
        Calendar cal = Calendar.getInstance();
        cal.setTime(d);
        return cal.get(Calendar.DAY_OF_MONTH) + " " + BULAN[cal.get(Calendar.MONTH)] + " " + cal.get(Calendar.YEAR);
    }

    /** Ikon "tukar" (anak panah dua hala) */
    private static final String SWAP_ICON =
        "<svg class=\"cl-svg\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"M8 3 4 7l4 4\"/><path d=\"M4 7h16\"/><path d=\"m16 21 4-4-4-4\"/><path d=\"M20 17H4\"/></svg>";
%>
<%
    @SuppressWarnings("unchecked")
    List<bean.Class> classList = (List<bean.Class>) request.getAttribute("classList");
    @SuppressWarnings("unchecked")
    List<Teacher> teachers = (List<Teacher>) request.getAttribute("teachers");
    @SuppressWarnings("unchecked")
    Map<Integer, String> teacherNames = (Map<Integer, String>) request.getAttribute("teacherNames");
    @SuppressWarnings("unchecked")
    Map<Integer, Integer> assessed = (Map<Integer, Integer>) request.getAttribute("assessed");
    String loadError = (String) request.getAttribute("loadError");
    int weekNo = request.getAttribute("weekNo") != null ? (Integer) request.getAttribute("weekNo") : 1;

    // Halaman ini mesti dibuka melalui ClassServlet
    if (classList == null && loadError == null) {
        response.sendRedirect(request.getContextPath() + "/ClassServlet");
        return;
    }
    if (classList == null) classList = new ArrayList<>();
    if (teachers == null) teachers = new ArrayList<>();
    if (teacherNames == null) teacherNames = new HashMap<>();
    if (assessed == null) assessed = new HashMap<>();

    // Kelas yang dikendalikan oleh setiap guru
    Map<Integer, List<bean.Class>> classesByTeacher = new HashMap<>();
    for (bean.Class c : classList) {
        if (c.getTeacherID() > 0) {
            classesByTeacher.computeIfAbsent(c.getTeacherID(), k -> new ArrayList<>()).add(c);
        }
    }

    int thisYear = Calendar.getInstance().get(Calendar.YEAR);
    String msg = request.getParameter("msg");
    String err = request.getParameter("error");
%>
<%
    // Jumlah murid & guru yang belum ada kelas
    int totalStudents = 0;
    for (bean.Class c : classList) totalStudents += c.getStudentCount();
    int freeTeachers = 0;
    for (Teacher t : teachers) {
        if (!classesByTeacher.containsKey(t.getTeacherID())) freeTeachers++;
    }
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Classes", "Kelas") %> - Keedflix Centre</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@500;600;700;800&display=swap">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/class.css?v=8">
</head>
<body>

<div class="app-layout">
    <aside class="app-sidebar-wrapper">
        <% request.setAttribute("activeTab", "class"); %>
        <jsp:include page="sidebar.jsp" />
    </aside>

    <main class="app-main-wrapper">
        <div class="app-header-wrapper">
            <jsp:include page="header.jsp" />
        </div>

        <div class="app-content-body">
            <div class="cl-page">

                <!-- ================= TAJUK ================= -->
                <div class="cl-top">
                    <div>
                        <div class="cl-kicker"><%= Lang.t(request, "CLASS MANAGEMENT", "PENGURUSAN KELAS") %></div>
                        <h1 class="cl-title"><%= Lang.t(request, "Classes", "Kelas") %></h1>
                        <p class="cl-subtitle"><%= Lang.t(request, "Registered classes, number of students and class teachers.", "Kelas yang didaftar, bilangan murid berdaftar dan guru yang mengendalikan.") %></p>
                    </div>
                    <button type="button" class="cl-btn cl-btn-coral" onclick="openAddDialog()"
                            <%= freeTeachers == 0 ? "disabled title=\"" + Lang.t(request, "Every teacher already has a class. Register a new teacher in the Teacher menu first.", "Tiada guru yang belum ada kelas. Daftar guru baharu di menu Guru dahulu.") + "\"" : "" %>>
                        <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 5v14"/><path d="M5 12h14"/></svg>
                        <span><%= Lang.t(request, "Add class", "Tambah kelas") %></span>
                    </button>
                </div>

                <!-- ================= MESEJ ================= -->
                <% if (loadError != null) { %>
                    <div class="cl-alert cl-alert-error"><%= esc(loadError) %></div>
                <% } %>
                <% if ("added".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success"><%= Lang.t(request, "New class added.", "Kelas baharu berjaya ditambah.") %></div>
                <% } else if ("updated".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success"><%= Lang.t(request, "Class details updated.", "Maklumat kelas berjaya dikemas kini.") %></div>
                <% } else if ("deleted".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success"><%= Lang.t(request, "Class deleted.", "Kelas berjaya dipadam.") %></div>
                <% } else if ("hasStudents".equals(err)) { %>
                    <div class="cl-alert cl-alert-error"><%= Lang.t(request, "This class still has students, so it cannot be deleted. Move the students to another class first.", "Kelas ini masih ada murid, jadi tidak boleh dipadam. Pindahkan murid ke kelas lain dahulu.") %></div>
                <% } else if ("changed".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success"><%= Lang.t(request, "Class teacher changed.", "Guru kelas berjaya ditukar.") %></div>
                <% } else if ("swapped".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success"><%= Lang.t(request, "Both teachers have swapped classes.", "Kedua-dua guru berjaya bertukar kelas.") %></div>
                <% } else if ("duplicate".equals(err)) { %>
                    <div class="cl-alert cl-alert-error"><%= Lang.t(request, "That class name already exists for the same year. Please use another name.", "Nama kelas itu sudah wujud untuk tahun yang sama. Sila guna nama lain.") %></div>
                <% } else if ("noTeacher".equals(err)) { %>
                    <div class="cl-alert cl-alert-error"><%= Lang.t(request, "Every class must have one class teacher. Please choose a teacher.", "Setiap kelas mesti ada seorang guru kelas. Sila pilih guru.") %></div>
                <% } else if ("teacherBusy".equals(err)) { %>
                    <div class="cl-alert cl-alert-error"><%= Lang.t(request, "The chosen teacher already has a class. Choose a teacher without a class.", "Guru yang dipilih sudah ada kelas. Pilih guru yang belum ada kelas.") %></div>
                <% } else if ("invalid".equals(err)) { %>
                    <div class="cl-alert cl-alert-error"><%= Lang.t(request, "Please enter a valid class name and academic year.", "Sila isi nama kelas dan tahun akademik yang sah.") %></div>
                <% } else if (err != null) { %>
                    <div class="cl-alert cl-alert-error"><%= Lang.t(request, "Sorry, the change could not be saved. Please try again.", "Maaf, perubahan tidak dapat disimpan. Sila cuba lagi.") %></div>
                <% } %>
                <% if (teachers.isEmpty()) { %>
                    <div class="cl-alert cl-alert-error"><%= Lang.t(request, "No registered teachers yet. Register a teacher first in the", "Belum ada guru berdaftar. Daftar guru dahulu di menu") %> <strong><%= Lang.t(request, "Teacher", "Guru") %></strong> <%= Lang.t(request, "menu before adding a class.", "sebelum menambah kelas.") %></div>
                <% } else if (freeTeachers == 0) { %>
                    <div class="cl-alert cl-alert-warn"><%= Lang.t(request, "All teachers already have a class. To add a new class, first register a new teacher in the", "Semua guru sudah ada kelas. Untuk tambah kelas baharu, daftar guru baharu di menu") %> <strong><%= Lang.t(request, "Teacher", "Guru") %></strong> <%= Lang.t(request, "menu.", "dahulu.") %></div>
                <% } %>

                <!-- ================= SENARAI KELAS ================= -->
                <section class="cl-card">
                    <div class="cl-card-head">
                        <h2 class="cl-card-title"><%= Lang.t(request, "Class list", "Senarai kelas") %></h2>
                        <span class="cl-pill"><%= classList.size() %> <%= Lang.t(request, "CLASSES", "KELAS") %></span>
                    </div>

                    <div class="cl-thead cl-grid-classes">
                        <span><%= Lang.t(request, "CLASS", "KELAS") %></span>
                        <span><%= Lang.t(request, "STUDENTS", "MURID BERDAFTAR") %></span>
                        <span><%= Lang.t(request, "CLASS TEACHER", "GURU YANG MENGENDALIKAN") %></span>
                        <span><%= Lang.t(request, "ACTIONS", "TINDAKAN") %></span>
                    </div>

                    <div class="cl-rows">
                        <% if (classList.isEmpty()) { %>
                            <div class="cl-empty"><%= Lang.t(request, "No classes yet. Press", "Belum ada kelas. Tekan") %> <strong><%= Lang.t(request, "Add class", "Tambah kelas") %></strong> <%= Lang.t(request, "to start.", "untuk mula.") %></div>
                        <% } %>
                        <% for (bean.Class c : classList) {
                               boolean hasTeacher = c.getTeacherID() > 0;
                               String tName = hasTeacher ? teacherNames.getOrDefault(c.getTeacherID(), Lang.t(request, "Teacher #", "Guru #") + c.getTeacherID()) : "";
                               String detailUrl = request.getContextPath() + "/ClassServlet?classId=" + c.getClassID(); %>
                            <div class="cl-row cl-grid-classes">
                                <div class="cl-cell">
                                    <a class="cl-class-link" href="<%= detailUrl %>"><%= esc(c.getClassName()) %></a>
                                    <div class="cl-age"><%= ageLabel(request, c.getClassName()) %></div>
                                </div>
                                <div class="cl-cell cl-seat">
                                    <span class="cl-num"><%= c.getStudentCount() %> / <%= ClassDAO.MAX_STUDENTS %></span>
                                    <% if (c.getStudentCount() >= ClassDAO.MAX_STUDENTS) { %>
                                        <span class="cl-pill cl-pill-peach"><%= Lang.t(request, "FULL", "PENUH") %></span>
                                    <% } %>
                                </div>

                                <div class="cl-cell">
                                    <% if (hasTeacher) { %>
                                        <span class="cl-person">
                                            <span class="cl-avatar"><%= esc(initials(tName)) %></span>
                                            <span class="cl-person-name"><%= esc(tName) %></span>
                                        </span>
                                    <% } else { %>
                                        <span class="cl-pill cl-pill-peach"><%= Lang.t(request, "NO TEACHER", "BELUM ADA GURU") %></span>
                                    <% } %>
                                </div>
                                <div class="cl-cell cl-actions">
                                    <a class="cl-btn cl-btn-sm" href="<%= detailUrl %>"><%= Lang.t(request, "View students", "Lihat murid") %></a>
                                    <button type="button" class="cl-btn cl-btn-sm"
                                            data-class-id="<%= c.getClassID() %>"
                                            data-class-name="<%= esc(c.getClassName()) %>"
                                            data-teacher-id="<%= c.getTeacherID() %>"
                                            data-teacher-name="<%= esc(tName) %>"
                                            data-students="<%= c.getStudentCount() %>"
                                            data-assessed="<%= assessed.getOrDefault(c.getClassID(), 0) %>"
                                            onclick="openTeacherDialog(this, 'list')">
                                        <%= hasTeacher ? Lang.t(request, "Change teacher", "Tukar guru") : Lang.t(request, "Assign teacher", "Tetapkan guru") %>
                                    </button>
                                    <span class="cl-icon-group">
                                        <button type="button" class="cl-icon-btn" title="Edit" aria-label="Edit <%= esc(c.getClassName()) %>"
                                                data-class-id="<%= c.getClassID() %>"
                                                data-class-name="<%= esc(c.getClassName()) %>"
                                                data-year="<%= c.getAcademicYear() %>"
                                                data-students="<%= c.getStudentCount() %>"
                                                onclick="openEditDialog(this)">
                                            <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg>
                                        </button>
                                        <button type="button" class="cl-icon-btn cl-icon-danger" title="<%= Lang.t(request, "Delete", "Padam") %>" aria-label="<%= Lang.t(request, "Delete", "Padam") %> <%= esc(c.getClassName()) %>"
                                                data-class-id="<%= c.getClassID() %>"
                                                data-class-name="<%= esc(c.getClassName()) %>"
                                                data-teacher-name="<%= esc(tName) %>"
                                                data-students="<%= c.getStudentCount() %>"
                                                onclick="openDeleteDialog(this)">
                                            <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M3 6h18"/><path d="M8 6V4h8v2"/><path d="M19 6l-1 14H6L5 6"/><path d="M10 11v5"/><path d="M14 11v5"/></svg>
                                        </button>
                                    </span>
                                </div>
                            </div>
                        <% } %>
                    </div>

                    <p class="cl-footnote">
                        <%= Lang.t(request, "Total:", "Jumlah") %> <%= totalStudents %> <%= Lang.t(request, "students. The limit for each class is", "murid. Had setiap kelas ialah") %> <%= ClassDAO.MAX_STUDENTS %> <%= Lang.t(request, "students.", "murid.") %>
                        <% if (freeTeachers > 0) { %>
                            <%= Lang.count(request, freeTeachers, "registered teacher has", "registered teachers have", "guru berdaftar") %> <%= Lang.t(request, "no class yet. Use Change teacher to assign a class.", "belum ditugaskan ke mana-mana kelas; tugaskan melalui Tukar guru pada kelas.") %>
                        <% } else { %>
                            <%= Lang.t(request, "All registered teachers are assigned to a class.", "Semua guru berdaftar sudah ditugaskan ke kelas.") %>
                        <% } %>
                    </p>
                </section>

            </div>
        </div>
    </main>
</div>


<%-- Data guru untuk JavaScript (dibaca melalui dataset, jadi nama dengan simbol pelik tetap selamat) --%>
<ul id="clTeacherData" hidden>
    <% for (Teacher t : teachers) {
           List<bean.Class> handled = classesByTeacher.getOrDefault(t.getTeacherID(), new ArrayList<>());
           StringBuilder ids = new StringBuilder();
           StringBuilder names = new StringBuilder();
           for (bean.Class hc : handled) {
               if (ids.length() > 0) { ids.append("|"); names.append("|"); }
               ids.append(hc.getClassID());
               names.append(hc.getClassName());
           } %>
        <li data-id="<%= t.getTeacherID() %>" data-name="<%= esc(t.getTeacherName()) %>"
            data-class-ids="<%= ids %>" data-class-names="<%= esc(names.toString()) %>"></li>
    <% } %>
</ul>

<!-- ================= DIALOG: TUKAR GURU KELAS ================= -->
<dialog id="teacherDialog" class="cl-modal" aria-labelledby="tdTitle">
    <form method="POST" action="${pageContext.request.contextPath}/ClassServlet" class="cl-modal-form">
        <input type="hidden" name="action" id="tdAction" value="changeTeacher">
        <input type="hidden" name="otherClassID" id="tdOtherClassID" value="">
        <input type="hidden" name="classID" id="tdClassID" value="">
        <input type="hidden" name="from" id="tdFrom" value="">

        <div class="cl-modal-head">
            <div>
                <span class="cl-chip-yellow" id="tdChip"></span>
                <h2 class="cl-modal-title" id="tdTitle"><%= Lang.t(request, "Change class teacher", "Tukar guru kelas") %></h2>
            </div>
            <button type="button" class="cl-close" onclick="closeDialog('teacherDialog')" aria-label="<%= Lang.t(request, "Close", "Tutup") %>">
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>
            </button>
        </div>

        <div class="cl-current">
            <span class="cl-avatar" id="tdCurAv"></span>
            <strong class="cl-current-name" id="tdCurName"></strong>
            <span class="cl-current-tag" id="tdCurTag"><%= Lang.t(request, "CURRENT TEACHER", "GURU SEMASA") %></span>
            <span class="cl-pill cl-pill-cream" id="tdCurCount"></span>
        </div>

        <p class="cl-field-label"><%= Lang.t(request, "Choose a new teacher", "Pilih guru baharu") %></p>
        <div class="cl-options" id="tdOptions"></div>
        <p class="cl-options-empty" id="tdNoOptions" hidden><%= Lang.t(request, "All other teachers already have a class. Register a new teacher in the Teacher menu first.", "Semua guru lain sudah ada kelas. Daftar guru baharu di menu Guru dahulu.") %></p>

        <div class="cl-preview" id="tdPreview" hidden>
            <div class="cl-preview-label"><%= Lang.t(request, "AFTER THE CHANGE", "SELEPAS DITUKAR") %></div>
            <p class="cl-preview-change" id="tdPreviewChange"></p>
            <p class="cl-preview-note" id="tdPreviewNote"></p>
        </div>

        <div class="cl-modal-actions">
            <button type="button" class="cl-btn" onclick="closeDialog('teacherDialog')"><%= Lang.t(request, "Cancel", "Batal") %></button>
            <button type="submit" class="cl-btn cl-btn-yellow" id="tdSubmit" disabled>
                <span><%= Lang.t(request, "Confirm change", "Sahkan pertukaran") %></span>
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>
            </button>
        </div>
    </form>
</dialog>

<!-- ================= DIALOG: EDIT KELAS ================= -->
<dialog id="editDialog" class="cl-modal" aria-labelledby="edTitle">
    <form method="POST" action="${pageContext.request.contextPath}/ClassServlet" class="cl-modal-form">
        <input type="hidden" name="action" value="updateClass">
        <input type="hidden" name="classID" id="edClassID" value="">

        <div class="cl-modal-head">
            <div>
                <span class="cl-chip-yellow" id="edChip"></span>
                <h2 class="cl-modal-title" id="edTitle"><%= Lang.t(request, "Edit class", "Edit kelas") %></h2>
            </div>
            <button type="button" class="cl-close" onclick="closeDialog('editDialog')" aria-label="<%= Lang.t(request, "Close", "Tutup") %>">
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>
            </button>
        </div>

        <div class="cl-field-row">
            <label class="cl-field">
                <span class="cl-field-label"><%= Lang.t(request, "Class name", "Nama kelas") %></span>
                <input type="text" class="cl-input" name="className" id="edName" maxlength="50" required oninput="checkAgeChange()">
            </label>
            <label class="cl-field cl-field-year">
                <span class="cl-field-label"><%= Lang.t(request, "Academic year", "Tahun akademik") %></span>
                <input type="number" class="cl-input" name="academicYear" id="edYear" min="2000" max="2100" required>
            </label>
        </div>

        <div class="cl-alert cl-alert-warn cl-modal-note" id="edAgeWarn" hidden></div>
        <p class="cl-modal-text"><%= Lang.t(request, "To change the class teacher, use the Change teacher button in the class list.", "Untuk tukar guru kelas, guna butang Tukar guru dalam senarai kelas.") %></p>

        <div class="cl-modal-actions">
            <button type="button" class="cl-btn" onclick="closeDialog('editDialog')"><%= Lang.t(request, "Cancel", "Batal") %></button>
            <button type="submit" class="cl-btn cl-btn-yellow">
                <span><%= Lang.t(request, "Save changes", "Simpan perubahan") %></span>
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>
            </button>
        </div>
    </form>
</dialog>

<!-- ================= DIALOG: PADAM KELAS ================= -->
<div class="nb-modal-overlay" id="deleteClassModal" onclick="if (event.target === this) closeDeleteDialog()">
    <div class="nb-modal-card" role="dialog" aria-modal="true" aria-labelledby="ddTitle">
        <div class="nb-modal-head">
            <h3 id="ddTitle"></h3>
            <button type="button" class="nb-modal-close" onclick="closeDeleteDialog()" aria-label="<%= Lang.t(request, "Close", "Tutup") %>">&times;</button>
        </div>

        <p class="nb-modal-text" id="ddText"></p>

        <form method="POST" action="${pageContext.request.contextPath}/ClassServlet" style="margin: 0;">
            <input type="hidden" name="action" value="deleteClass">
            <input type="hidden" name="classID" id="ddClassID" value="">

            <div class="nb-modal-footer">
                <button type="button" class="nb-pill-btn nb-btn-white" id="ddCancel" onclick="closeDeleteDialog()"></button>
                <button type="submit" class="nb-pill-btn nb-btn-coral" id="ddSubmit"><%= Lang.t(request, "Yes, Delete Class", "Ya, Padam Kelas") %></button>
            </div>
        </form>
    </div>
</div>

<!-- ================= DIALOG: TAMBAH KELAS ================= -->
<dialog id="addDialog" class="cl-modal" aria-labelledby="adTitle">
    <form method="POST" action="${pageContext.request.contextPath}/ClassServlet" class="cl-modal-form">
        <input type="hidden" name="action" value="addClass">

        <div class="cl-modal-head">
            <div>
                <span class="cl-chip-yellow"><%= Lang.t(request, "NEW CLASS", "KELAS BAHARU") %></span>
                <h2 class="cl-modal-title" id="adTitle"><%= Lang.t(request, "Add class", "Tambah kelas") %></h2>
            </div>
            <button type="button" class="cl-close" onclick="closeDialog('addDialog')" aria-label="<%= Lang.t(request, "Close", "Tutup") %>">
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>
            </button>
        </div>

        <div class="cl-field-row">
            <label class="cl-field">
                <span class="cl-field-label"><%= Lang.t(request, "Class name", "Nama kelas") %></span>
                <input type="text" class="cl-input" name="className" maxlength="50" required placeholder="<%= Lang.t(request, "Example: Kindergarten 5C", "Contoh: Kindergarten 5C") %>">
            </label>
            <label class="cl-field cl-field-year">
                <span class="cl-field-label"><%= Lang.t(request, "Academic year", "Tahun akademik") %></span>
                <input type="number" class="cl-input" name="academicYear" min="2000" max="2100" required value="<%= thisYear %>">
            </label>
        </div>

        <p class="cl-field-label"><%= Lang.t(request, "Choose the class teacher", "Pilih guru kelas") %></p>
        <div class="cl-options" id="adOptions"></div>
        <p class="cl-options-empty" id="adNoOptions" hidden><%= Lang.t(request, "All teachers already have a class. Register a new teacher in the Teacher menu first.", "Semua guru sudah ada kelas. Daftar guru baharu di menu Guru dahulu.") %></p>

        <div class="cl-modal-actions">
            <button type="button" class="cl-btn" onclick="closeDialog('addDialog')"><%= Lang.t(request, "Cancel", "Batal") %></button>
            <button type="submit" class="cl-btn cl-btn-yellow" id="adSubmit" disabled>
                <span><%= Lang.t(request, "Add class", "Tambah kelas") %></span>
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>
            </button>
        </div>
    </form>
</dialog>

<script>
    var WEEK_NO = <%= weekNo %>;

    var TEACHERS = Array.prototype.map.call(document.querySelectorAll("#clTeacherData li"), function (li) {
        return {
            id: li.dataset.id,
            name: li.dataset.name,
            classIds: li.dataset.classIds ? li.dataset.classIds.split("|") : [],
            classNames: li.dataset.classNames ? li.dataset.classNames.split("|") : []
        };
    });

    function findTeacher(id) {
        for (var i = 0; i < TEACHERS.length; i++) {
            if (TEACHERS[i].id === String(id)) return TEACHERS[i];
        }
        return null;
    }

    function initialsOf(name) {
        var parts = (name || "").trim().split(/\s+/);
        if (!parts[0]) return "?";
        return (parts[0].charAt(0) + (parts[1] ? parts[1].charAt(0) : "")).toUpperCase();
    }

    function el(tag, cls, text) {
        var e = document.createElement(tag);
        if (cls) e.className = cls;
        if (text !== undefined) e.textContent = text;
        return e;
    }

    function closeDialog(id) {
        document.getElementById(id).close();
    }

    /* Bina pilihan guru. Guru yang belum ada kelas disusun dahulu dan dipilih secara automatik. Guru yang sudah ada kelas dikunci,
       kecuali canSwap = true: guru yang ada satu kelas boleh bertukar kelas sesama sendiri. */
    function buildOptions(box, submitBtn, excludeId, onPick, onlyFree, canSwap) {
        box.innerHTML = "";
        // onlyFree = true: tunjuk guru yang belum ada kelas sahaja (borang Tambah kelas)
        var list = TEACHERS.filter(function (t) {
            return t.id !== String(excludeId) && (!onlyFree || t.classIds.length === 0);
        });
        list.sort(function (a, b) {
            if ((a.classIds.length === 0) !== (b.classIds.length === 0)) return a.classIds.length === 0 ? -1 : 1;
            return a.name.localeCompare(b.name);
        });

        var first = null, pickable = 0, swapHead = false;
        list.forEach(function (t) {
            var free = t.classIds.length === 0;
            var swap = !free && !!canSwap && t.classIds.length === 1;
            if (free || swap) pickable++;
            if (swap && !swapHead) {
                if (!first) box.appendChild(el("p", "cl-options-none", "<%= Lang.t(request, "Every teacher already has a class right now.", "Tiada guru yang belum ada kelas buat masa ini.") %>"));
                box.appendChild(el("p", "cl-options-head", "<%= Lang.t(request, "Or swap classes between teachers", "Atau tukar kelas sesama sendiri") %>"));
                swapHead = true;
            }
            var label = el("label", "cl-option" + (free || swap ? "" : " is-locked"));
            var radio = el("input");
            radio.type = "radio";
            radio.name = "teacherID";
            radio.value = t.id;
            radio.required = true;
            radio.disabled = !free && !swap;   // sudah ada kelas: dikunci

            var text = el("span", "cl-option-text");
            text.appendChild(el("strong", "", t.name));
            text.appendChild(el("small", "", free ? "<%= Lang.t(request, "Not assigned to a class", "Belum ditugaskan ke kelas") %>" : (swap ? "<%= Lang.t(request, "Now teaching ", "Sekarang mengendalikan ") %>" : "<%= Lang.t(request, "Already teaching ", "Sudah mengendalikan ") %>") + t.classNames.join(", ")));

            var chip = el("span", "cl-pill " + (free ? "cl-pill-mint" : swap ? "cl-pill-peach" : "cl-pill-cream"),
                          free ? "<%= Lang.t(request, "AVAILABLE", "BOLEH DIPILIH") %>" : swap ? "<%= Lang.t(request, "SWAP", "TUKAR SESAMA") %>" : "<%= Lang.t(request, "HAS A CLASS", "ADA KELAS") %>");

            label.appendChild(radio);
            label.appendChild(el("span", "cl-radio"));
            label.appendChild(text);
            label.appendChild(chip);
            box.appendChild(label);

            radio.addEventListener("change", function () {
                box.querySelectorAll(".cl-option").forEach(function (o) { o.classList.remove("selected"); });
                label.classList.add("selected");
                submitBtn.disabled = false;
                if (onPick) onPick(t);
            });
            if (free && !first) first = radio;
        });

        submitBtn.disabled = true;
        if (first) {
            first.checked = true;
            first.dispatchEvent(new Event("change"));
        }
        // Bilangan guru yang boleh dipilih
        return pickable;
    }

    /* Buka dialog Tukar guru dari butang yang ada data-* kelas */
    function openTeacherDialog(btn, from) {
        var d = btn.dataset;
        var students = parseInt(d.students, 10) || 0;
        var done = parseInt(d.assessed, 10) || 0;
        var curId = d.teacherId;
        var cur = curId !== "0" ? findTeacher(curId) : null;
        var curName = curId !== "0" ? (d.teacherName || (cur ? cur.name : "")) : "";

        document.getElementById("tdClassID").value = d.classId;
        document.getElementById("tdFrom").value = from || "";
        document.getElementById("tdChip").textContent = d.className;
        document.getElementById("tdCurAv").textContent = curName ? initialsOf(curName) : "?";
        document.getElementById("tdCurName").textContent = curName || "<%= Lang.t(request, "No class teacher yet", "Belum ada guru kelas") %>";
        document.getElementById("tdCurTag").hidden = !curName;
        document.getElementById("tdCurCount").textContent = students + (students === 1 ? "<%= Lang.t(request, " STUDENT", " MURID") %>" : "<%= Lang.t(request, " STUDENTS", " MURID") %>");

        var preview = document.getElementById("tdPreview");
        preview.hidden = true;

        var count = buildOptions(document.getElementById("tdOptions"), document.getElementById("tdSubmit"), curId, function (t) {
            var change = document.getElementById("tdPreviewChange");
            change.innerHTML = "";
            change.appendChild(el("strong", "", d.className));
            change.appendChild(document.createTextNode(": " + (curName || "<%= Lang.t(request, "No teacher yet", "Belum ada guru") %>") + " "));
            change.appendChild(el("span", "cl-arrow", "→"));
            change.appendChild(document.createTextNode(" "));
            change.appendChild(el("strong", "", t.name));

            // Guru yang sudah ada kelas: kedua-dua guru bertukar kelas serentak
            var swap = t.classIds.length > 0;
            document.getElementById("tdAction").value = swap ? "swapTeachers" : "changeTeacher";
            document.getElementById("tdOtherClassID").value = swap ? t.classIds[0] : "";
            if (swap) {
                change.appendChild(el("br"));
                change.appendChild(el("strong", "", t.classNames[0]));
                change.appendChild(document.createTextNode(": " + t.name + " "));
                change.appendChild(el("span", "cl-arrow", "→"));
                change.appendChild(document.createTextNode(" "));
                change.appendChild(el("strong", "", curName));
                document.getElementById("tdPreviewNote").textContent =
                    "<%= Lang.t(request, "Both teachers swap classes at the same time. Saved student assessments do not change.", "Kedua-dua guru bertukar kelas serentak. Penilaian murid yang sudah disimpan tidak berubah.") %>";
                preview.hidden = false;
                return;
            }

            var note = "";
            if (curName) {
                var others = [];
                if (cur) {
                    cur.classIds.forEach(function (cid, i) {
                        if (cid !== String(d.classId)) others.push(cur.classNames[i]);
                    });
                }
                note = others.length === 0
                    ? curName + "<%= Lang.t(request, " will no longer have a class. ", " tidak lagi mengendalikan kelas. ") %>"
                    : curName + "<%= Lang.t(request, " still teaches ", " masih mengendalikan ") %>" + others.join(", ") + ". ";
            }
            if (done > 0) {
                note += "<%= Lang.t(request, "The draft assessment for Week ", "Draf penilaian Minggu ") %>" + WEEK_NO + " (" + done + "<%= Lang.t(request, " of ", " daripada ") %>" + students +
                        "<%= Lang.t(request, " students) stays and the new teacher can continue it.", " murid) kekal dan boleh disambung oleh guru baharu.") %>";
            } else {
                note += "<%= Lang.t(request, "The assessment for Week ", "Penilaian Minggu ") %>" + WEEK_NO + "<%= Lang.t(request, " has not started, so the new teacher can begin from the start.", " belum bermula, jadi guru baharu boleh mula dari awal.") %>";
            }
            document.getElementById("tdPreviewNote").textContent = note;
            preview.hidden = false;
        }, false, !!curName);
        document.getElementById("tdNoOptions").hidden = count > 0;

        document.getElementById("teacherDialog").showModal();
    }

    function openAddDialog() {
        var form = document.querySelector("#addDialog form");
        form.reset();
        var count = buildOptions(document.getElementById("adOptions"), document.getElementById("adSubmit"), null, null, true);
        document.getElementById("adNoOptions").hidden = count > 0;
        document.getElementById("addDialog").showModal();
        form.querySelector("[name=className]").focus();
    }

    /* Umur ikut nombor dalam nama kelas (sama seperti ageLabel) */
    function ageOf(name) {
        if (name.indexOf("6") >= 0) return "6";
        if (name.indexOf("4") >= 0) return "4";
        return "5";
    }

    var editing = null;

    function openEditDialog(btn) {
        editing = btn.dataset;
        document.getElementById("edClassID").value = editing.classId;
        document.getElementById("edChip").textContent = editing.className;
        document.getElementById("edName").value = editing.className;
        document.getElementById("edYear").value = editing.year;
        checkAgeChange();
        document.getElementById("editDialog").showModal();
        document.getElementById("edName").focus();
    }

    /* Beri amaran jika nama baharu mengubah umur kelas yang sudah ada murid */
    function checkAgeChange() {
        var from = ageOf(editing.className), to = ageOf(document.getElementById("edName").value);
        var warn = document.getElementById("edAgeWarn");
        warn.hidden = from === to || editing.students === "0";
        warn.textContent = "<%= Lang.t(request, "This name changes the class age from ", "Nama ini menukar umur kelas daripada ") %>" + from + "<%= Lang.t(request, " to ", " kepada ") %>" + to +
            "<%= Lang.t(request, " years old. The ages of its students (count: ", " tahun. Umur murid dalam kelas ini (bilangan: ") %>" + editing.students + "<%= Lang.t(request, ") will not change.", ") tidak akan berubah.") %>";
    }

    function openDeleteDialog(btn) {
        var d = btn.dataset;
        var students = parseInt(d.students, 10) || 0;
        var blocked = students > 0;
        var text = document.getElementById("ddText");

        document.getElementById("ddClassID").value = d.classId;
        document.getElementById("ddTitle").textContent = blocked
            ? "<%= Lang.t(request, "Class cannot be deleted yet", "Kelas belum boleh dipadam") %>"
            : "<%= Lang.t(request, "Confirm Class Deletion", "Sahkan Pemadaman Kelas") %>";

        text.textContent = "";
        if (blocked) {
            text.appendChild(el("strong", "", d.className));
            text.appendChild(document.createTextNode("<%= Lang.t(request, " still has ", " masih ada ") %>" + students + (students === 1 ? "<%= Lang.t(request, " student. ", " murid. ") %>" : "<%= Lang.t(request, " students. ", " murid. ") %>") +
                "<%= Lang.t(request, "Move every student to another class first: open the student profile in Student Directory and press Edit.", "Pindahkan semua murid ke kelas lain dahulu: buka profil murid di Senarai Murid dan tekan Edit.") %>"));
        } else {
            text.appendChild(document.createTextNode("<%= Lang.t(request, "Are you sure you want to delete ", "Adakah anda pasti mahu memadam ") %>"));
            text.appendChild(el("strong", "", d.className));
            text.appendChild(document.createTextNode("? " + (d.teacherName ? d.teacherName + "<%= Lang.t(request, " will no longer have a class. ", " tidak lagi mengendalikan kelas. ") %>" : "") +
                "<%= Lang.t(request, "This action cannot be undone.", "Tindakan ini tidak boleh dibatalkan.") %>"));
        }

        document.getElementById("ddSubmit").hidden = blocked;
        document.getElementById("ddSubmit").disabled = blocked;
        document.getElementById("ddCancel").textContent = blocked ? "<%= Lang.t(request, "Close", "Tutup") %>" : "<%= Lang.t(request, "Cancel", "Batal") %>";
        document.getElementById("deleteClassModal").classList.add("show");
        document.getElementById("ddCancel").focus();
    }

    function closeDeleteDialog() {
        document.getElementById("deleteClassModal").classList.remove("show");
    }

    document.addEventListener("keydown", function (e) {
        if (e.key === "Escape") closeDeleteDialog();
    });

    // Klik di luar kotak dialog untuk tutup
    document.querySelectorAll(".cl-modal").forEach(function (dlg) {
        dlg.addEventListener("click", function (e) {
            if (e.target === dlg) dlg.close();
        });
    });
</script>
<jsp:include page="icons.jsp" />
</body>
</html>
