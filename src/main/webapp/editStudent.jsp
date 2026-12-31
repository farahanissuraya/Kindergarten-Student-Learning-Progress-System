<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="java.util.Map"%>
<%@ page import="bean.Parent"%>
<%@ page import="bean.Student"%>
<%@ page import="dao.ClassDAO"%>
<%@ page import="util.IconUtil"%>

<%!
    private static String h(String s) {
        return s == null ? "" : s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }
%>
<%
    Student student = (Student) request.getAttribute("student");
    Parent parent = (Parent) request.getAttribute("parent");
    if (student == null || parent == null) {
        response.sendRedirect(request.getContextPath() + "/StudentDirectoryServlet");
        return;
    }

    Map<Integer, String[]> classes = (Map<Integer, String[]>) request.getAttribute("classes");
    int currentClassID = (Integer) request.getAttribute("currentClassID");
    String siblings = (String) request.getAttribute("siblings");
    String errorMessage = (String) request.getAttribute("errorMessage");

    int sid = student.getStudentID();
    int age = (student.getStudentAge() != null) ? student.getStudentAge() : 0;
    boolean isGirl = "Girl".equalsIgnoreCase(student.getStudentGender()) || "Female".equalsIgnoreCase(student.getStudentGender());
    String profileUrl = request.getContextPath() + "/studentProfile?studentId=" + sid;
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Edit Student", "Edit Murid") %> - Keedflix Centre</title>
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
            <div class="tp-edit-container">

                <div class="tp-top-bar">
                    <div>
                        <span class="tp-kicker-pill"><%= Lang.t(request, "CHANGE STUDENT DETAILS", "UBAH MAKLUMAT MURID") %></span>
                        <h1 class="tp-main-title"><%= Lang.t(request, "Edit Student", "Edit Murid") %></h1>
                    </div>
                    <a href="<%= profileUrl %>" class="nb-pill-btn nb-btn-white">
                        <span>&larr; <%= Lang.t(request, "Back to profile", "Kembali ke profil") %></span>
                    </a>
                </div>

                <% if (errorMessage != null) { %>
                    <div class="nb-alert-banner nb-alert-error">
                        <%= IconUtil.icon("AlertTriangle", "icon-sm") %>
                        <span><%= errorMessage %> <%= Lang.t(request, "Nothing has been saved yet.", "Perubahan belum disimpan.") %></span>
                    </div>
                <% } %>

                <form action="${pageContext.request.contextPath}/studentProfile" method="POST">
                    <input type="hidden" name="studentId" value="<%= sid %>">

                    <!-- MURID -->
                    <div class="tp-edit-card">
                        <div class="tp-edit-head">
                            <div class="tp-edit-title-row">
                                <%= IconUtil.icon("Smile", "icon-sm") %>
                                <h2><%= Lang.t(request, "Student details", "Maklumat murid") %></h2>
                            </div>
                            <span class="tp-staff-right">ID: <%= sid %></span>
                        </div>
                        <p class="tp-edit-sub"><%= Lang.t(request, "Fields marked * are required.", "Ruang bertanda * wajib diisi.") %></p>

                        <div class="tp-form-group">
                            <label for="studentName"><%= Lang.t(request, "Full name", "Nama penuh") %> *</label>
                            <input type="text" id="studentName" name="studentName" class="tp-pill-input" maxlength="100" value="<%= h(student.getStudentName()) %>" required>
                        </div>

                        <div class="tp-grid-2">
                            <div class="tp-form-group">
                                <label for="studentIC"><%= Lang.t(request, "IC number", "No. kad pengenalan") %></label>
                                <input type="text" id="studentIC" name="studentIC" class="tp-pill-input" maxlength="20" value="<%= h(student.getStudentIC()) %>">
                            </div>
                            <div class="tp-form-group">
                                <label for="studentGender"><%= Lang.t(request, "Gender", "Jantina") %> *</label>
                                <select id="studentGender" name="studentGender" class="tp-pill-input">
                                    <option value="Boy" <%= isGirl ? "" : "selected" %>><%= Lang.t(request, "Boy", "Lelaki") %></option>
                                    <option value="Girl" <%= isGirl ? "selected" : "" %>><%= Lang.t(request, "Girl", "Perempuan") %></option>
                                </select>
                            </div>
                        </div>

                        <div class="tp-grid-2">
                            <div class="tp-form-group">
                                <label for="studentAge"><%= Lang.t(request, "Age", "Umur") %> *</label>
                                <select id="studentAge" name="studentAge" class="tp-pill-input" onchange="checkAgeClass()" required>
                                    <option value=""><%= Lang.t(request, "Choose age", "Pilih umur") %></option>
                                    <% for (int a = 4; a <= 6; a++) { %>
                                        <option value="<%= a %>" <%= a == age ? "selected" : "" %>><%= a %> <%= Lang.t(request, "years", "tahun") %></option>
                                    <% } %>
                                </select>
                            </div>
                            <div class="tp-form-group">
                                <label for="classID"><%= Lang.t(request, "Class", "Kelas") %> *</label>
                                <select id="classID" name="classID" class="tp-pill-input" onchange="checkAgeClass()" required>
                                    <option value=""><%= Lang.t(request, "Choose class", "Pilih kelas") %></option>
                                    <% for (Map.Entry<Integer, String[]> c : classes.entrySet()) {
                                           int cid = c.getKey();
                                           String cName = c.getValue()[0];
                                           boolean full = cid != currentClassID && Integer.parseInt(c.getValue()[1]) >= ClassDAO.MAX_STUDENTS; %>
                                        <option value="<%= cid %>" data-name="<%= h(cName) %>" <%= cid == student.getClassID() && !full ? "selected" : "" %> <%= full ? "disabled" : "" %>>
                                            <%= h(cName) %> (<%= c.getValue()[1] %>/<%= ClassDAO.MAX_STUDENTS %>)<%= full ? Lang.t(request, " FULL", " PENUH") : "" %>
                                        </option>
                                    <% } %>
                                </select>
                            </div>
                        </div>
                        <div class="sp-warn" id="ageClassWarn" style="display: none;"><%= Lang.t(request, "The age does not match this class. Please check before saving.", "Umur tidak sepadan dengan kelas ini. Sila semak sebelum simpan.") %></div>
                    </div>

                    <!-- PENJAGA -->
                    <div class="tp-edit-card sp-progress-card">
                        <div class="tp-edit-head">
                            <div class="tp-edit-title-row">
                                <%= IconUtil.icon("Users", "icon-sm") %>
                                <h2><%= Lang.t(request, "Guardian details", "Maklumat penjaga") %></h2>
                            </div>
                        </div>
                        <p class="tp-edit-sub">
                            <%= Lang.t(request, "The guardian uses this email to log in.", "Penjaga guna emel ini untuk log masuk.") %>
                            <% if (siblings != null && !siblings.isEmpty()) { %>
                                <%= Lang.t(request, "Changes here also apply to siblings:", "Perubahan di sini turut melibatkan adik-beradik:") %> <strong><%= h(siblings) %></strong>.
                            <% } %>
                        </p>

                        <div class="tp-form-group">
                            <label for="parentName"><%= Lang.t(request, "Name", "Nama") %> *</label>
                            <input type="text" id="parentName" name="parentName" class="tp-pill-input" maxlength="100" value="<%= h(parent.getParentName()) %>" required>
                        </div>
                        <div class="tp-grid-2">
                            <div class="tp-form-group">
                                <label for="parentPhone"><%= Lang.t(request, "Phone number", "No. telefon") %> *</label>
                                <input type="text" id="parentPhone" name="parentPhone" class="tp-pill-input" maxlength="15" value="<%= h(parent.getParentPhoneNumber()) %>" required>
                            </div>
                            <div class="tp-form-group">
                                <label for="parentEmail"><%= Lang.t(request, "Email address", "Alamat emel") %> *</label>
                                <input type="email" id="parentEmail" name="parentEmail" class="tp-pill-input" maxlength="100" value="<%= h(parent.getParentEmail()) %>" required>
                            </div>
                        </div>
                        <div class="tp-form-group">
                            <label for="parentAddress"><%= Lang.t(request, "Address", "Alamat") %></label>
                            <input type="text" id="parentAddress" name="parentAddress" class="tp-pill-input" maxlength="255" value="<%= h(parent.getParentAddress()) %>">
                        </div>

                        <div class="sp-form-actions">
                            <a href="<%= profileUrl %>" class="nb-pill-btn nb-btn-white"><%= Lang.t(request, "Cancel", "Batal") %></a>
                            <button type="submit" class="nb-pill-btn nb-btn-yellow"><%= Lang.t(request, "Save changes", "Simpan perubahan") %> &#10003;</button>
                        </div>
                    </div>
                </form>

            </div>
        </div>
    </main>
</div>

<script>
    // Beri amaran jika umur tidak sepadan dengan nombor dalam nama kelas (contoh: 5 tahun, Kindergarten 6C)
    function checkAgeClass() {
        const age = document.getElementById('studentAge').value;
        const option = document.getElementById('classID').selectedOptions[0];
        const match = ((option && option.dataset.name) || '').match(/[456]/);
        const mismatch = age !== '' && match !== null && match[0] !== age;
        document.getElementById('ageClassWarn').style.display = mismatch ? 'block' : 'none';
    }
    checkAgeClass();
</script>

<jsp:include page="icons.jsp" />
</body>
</html>
