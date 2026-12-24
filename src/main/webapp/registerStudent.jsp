<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="java.util.List"%>
<%@ page import="java.util.Map"%>
<%@ page import="java.util.LinkedHashMap"%>
<%@ page import="bean.Parent"%>
<%@ page import="util.IconUtil"%>
<%@ page import="dao.ClassDAO"%>

<%!
    // info = [classID, className, teacherName, bilangan murid]
    private int pupilsOf(String[] info) {
        try { return Integer.parseInt(info[3]); } catch (Exception e) { return 0; }
    }
    private boolean isFull(String[] info) {
        return pupilsOf(info) >= ClassDAO.MAX_STUDENTS;
    }
%>

<%
    List<Parent> existingParents = (List<Parent>) request.getAttribute("existingParents");
    Map<Integer, String> parentChildrenMap = (Map<Integer, String>) request.getAttribute("parentChildrenMap");
    Map<Integer, String[]> ageCohortMap = (Map<Integer, String[]>) request.getAttribute("ageCohortMap");

    // Jika halaman dibuka terus melalui URL .jsp tanpa melalui Servlet, redirect ke Servlet
    if (existingParents == null) {
        response.sendRedirect("RegisterStudentServlet");
        return;
    }

    if (ageCohortMap == null || ageCohortMap.isEmpty()) {
        ageCohortMap = new LinkedHashMap<>();
        ageCohortMap.put(4, new String[]{"1", "Kindergarten 4A", "Aina Mardhiah"});
        ageCohortMap.put(5, new String[]{"2", "Kindergarten 5B", "Clara Davis"});
        ageCohortMap.put(6, new String[]{"3", "Kindergarten 6C", "Ahmad Razak"});
    }

    // Pilihan asal ialah 5 tahun. Jika kelas itu penuh, guna umur lain yang masih ada tempat.
    int defaultAge = 5;
    boolean allFull = true;
    for (int a : new int[]{5, 4, 6}) {
        if (ageCohortMap.containsKey(a) && !isFull(ageCohortMap.get(a))) {
            defaultAge = a;
            allFull = false;
            break;
        }
    }
    String errorMessage = (String) request.getAttribute("errorMessage");
    String[] defaultCohort = ageCohortMap.getOrDefault(defaultAge, new String[]{"2", "Kindergarten 5B", "Clara Davis"});
    int parentCount = existingParents.size();
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <title>Keedflix Centre - <%= Lang.t(request, "Register Student", "Daftar Murid") %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/registerStudent.css?v=3">
</head>
<body>

    <div class="app-layout">
        <!-- Sidebar -->
        <aside class="app-sidebar-wrapper">
            <jsp:include page="sidebar.jsp" />
        </aside>

        <!-- Main Content -->
        <main class="app-main-wrapper">
            <div class="app-header-wrapper">
                <jsp:include page="header.jsp" />
            </div>

            <div class="app-content-body">
                <div class="register-container">
                    
                    <!-- Header -->
                    <div class="page-header">
                        <div>
                            <span class="page-badge"><%= Lang.t(request, "Student Enrollment Portal", "Portal Pendaftaran Murid") %></span>
                            <h1 class="page-title"><%= Lang.t(request, "Register Student", "Daftar Murid") %></h1>
                        </div>
                        <a href="StudentDirectoryServlet?tab=directory" class="btn-neo">
                            <%= IconUtil.icon("ArrowLeft", "icon-sm") %>
                            <span><%= Lang.t(request, "Back to Directory", "Kembali ke Direktori") %></span>
                        </a>
                    </div>

                    <!-- Step Indicators -->
                    <div class="steps-wrapper">
                        <div id="ind-step1" class="step-pill active parent-step">
                            <div class="step-num">1</div>
                            <div>
                                <div style="font-weight: 900; font-size: 0.9rem;"><%= Lang.t(request, "Parent's Information", "Maklumat Penjaga") %></div>
                                <div id="step1-sub" style="font-size: 0.72rem; color: #475569; font-weight: 700;"><%= Lang.t(request, "Step 1: Parent details", "Langkah 1: Maklumat Penjaga") %></div>
                            </div>
                        </div>
                        <div id="ind-step2" class="step-pill student-step">
                            <div class="step-num">2</div>
                            <div>
                                <div style="font-weight: 900; font-size: 0.9rem;"><%= Lang.t(request, "Student's Information", "Maklumat Murid") %></div>
                                <div style="font-size: 0.72rem; color: #475569; font-weight: 700;"><%= Lang.t(request, "Step 2: Student details", "Langkah 2: Maklumat Murid") %></div>
                            </div>
                        </div>
                    </div>

                    <!-- ERROR MESSAGE -->
                    <div id="error-msg" class="error-box" <%= errorMessage != null ? "style=\"display: flex;\"" : "" %>>
                        <%= IconUtil.icon("AlertCircle", "icon-sm") %>
                        <span id="error-text"><%= errorMessage != null ? errorMessage : Lang.t(request, "Please fill in all required details.", "Sila isikan semua maklumat yang wajib.") %></span>
                    </div>

                    <!-- MAIN FORM (POST ke Servlet) -->
                    <form action="RegisterStudentServlet" method="POST" id="registerForm">
                        <!-- Hidden field untuk simpan ID jika memilih penjaga sedia ada -->
                        <input type="hidden" name="existingParentId" id="existingParentId" value="">
                        <input type="hidden" id="selectedParentChildren" value="">
                        
                        <!-- ================= CARD 1: PARENT ================= -->
                        <div id="card-step1" class="form-card">
                            <div style="display: flex; justify-content: space-between; align-items: flex-start; border-bottom: 2px solid #E2E8F0; padding-bottom: 14px; margin-bottom: 20px; gap: 12px; flex-wrap: wrap;">
                                <div>
                                    <div style="display: flex; align-items: center; gap: 10px; flex-wrap: wrap;">
                                        <h2 style="margin: 0; font-weight: 900; display: flex; align-items: center; gap: 8px;">
                                            <%= IconUtil.icon("Users", "icon-md") %>
                                            <span><%= Lang.t(request, "Parent's Information", "Maklumat Penjaga") %></span>
                                        </h2>
                                        <span id="selectedBadge" class="badge-selected-mint">
                                            <%= IconUtil.icon("CheckCircle", "icon-xs") %> <%= Lang.t(request, "SELECTED / SAVED DATA", "DIPILIH / DATA TERSIMPAN") %>
                                        </span>
                                    </div>
                                    <p id="parentCardHelper" style="margin: 6px 0 0 0; font-size: 0.78rem; color: #64748B; font-weight: 600;">
                                        <%= Lang.t(request, "Type the parent's full name. If the parent is already registered, choose from the list to fill in the form automatically.", "Taip nama penuh penjaga — jika penjaga sudah berdaftar, pilih daripada senarai untuk isi borang secara automatik.") %>
                                    </p>
                                </div>
                                <div style="text-align: right;">
                                    <span style="font-size: 0.75rem; font-weight: 800; color: #64748B; display: block;"><%= Lang.t(request, "Step 1 of 2", "Langkah 1 daripada 2") %></span>
                                    <button type="button" id="resetParentLink" onclick="clearSelectedParent()" style="display: none; background: none; border: none; color: #EF4444; font-weight: 800; font-size: 0.75rem; cursor: pointer; padding: 4px 0 0 0;">
                                        (<%= Lang.t(request, "Cancel / Click X to change parent", "Batal / Klik X untuk tukar penjaga") %>)
                                    </button>
                                </div>
                            </div>
                            
                            <!-- Full Name + Existing Parent Dropdown -->
                            <div class="form-row">
                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; flex-wrap: wrap; gap: 6px;">
                                        <label class="neo-label" style="margin-bottom: 0;">
                                            <%= IconUtil.icon("User", "icon-xs") %> <%= Lang.t(request, "Full Name", "Nama Penuh") %>
                                        </label>
                                    </div>

                                    <div class="parent-search-wrapper" id="parentSearchWrapper">
                                        <input type="text" name="parentName" id="parentName" class="neo-input" 
                                               placeholder="<%= Lang.t(request, "e.g. Sarah Vance (type a name to search existing records)", "cth. Sarah Vance (taip nama untuk cari rekod sedia ada)") %>" 
                                               autocomplete="off"
                                               oninput="filterParentDropdown()" required>
                                        <button type="button" id="clearParentBtn" class="clear-parent-btn" onclick="clearSelectedParent()" title="<%= Lang.t(request, "Clear selected parent", "Batal pilihan penjaga") %>">
                                            <%= IconUtil.icon("X", "icon-xs") %>
                                        </button>

                                        <!-- Dropdown Senarai Penjaga Berdaftar -->
                                        <div class="parent-dropdown" id="parentDropdown">
                                            <div class="dropdown-header">
                                                <span style="display: inline-flex; align-items: center; gap: 6px;">
                                                    <%= IconUtil.icon("UserCheck", "icon-xs") %>
                                                    <%= Lang.t(request, "Registered Parents", "Penjaga Sudah Berdaftar Disimpan") %> (<span id="visibleParentCount"><%= parentCount %></span>)
                                                </span>
                                                <span style="color: #64748B; font-weight: 700;"><%= Lang.t(request, "Click to fill in all details", "Klik untuk auto-isi semua maklumat") %></span>
                                            </div>

                                            <% if (existingParents.isEmpty()) { %>
                                                <div style="padding: 12px; text-align: center; font-size: 0.8rem; color: #64748B; font-weight: 700;">
                                                    <%= Lang.t(request, "No registered parents yet. Continue filling in the form for a new parent.", "Tiada rekod penjaga sedia ada. Teruskan mengisi borang untuk penjaga baharu.") %>
                                                </div>
                                            <% } else { 
                                                for (Parent p : existingParents) {
                                                    String pName = p.getParentName() != null ? p.getParentName() : "";
                                                    String pEmail = p.getParentEmail() != null ? p.getParentEmail() : "";
                                                    String pPhone = p.getParentPhoneNumber() != null ? p.getParentPhoneNumber() : "";
                                                    String pIc = p.getParentIC() != null ? p.getParentIC() : "";
                                                    String pGender = p.getParentGender() != null ? p.getParentGender() : "Female";
                                                    String pAddress = p.getParentAddress() != null ? p.getParentAddress() : "";
                                                    String childrenNames = (parentChildrenMap != null && parentChildrenMap.containsKey(p.getParentID()))
                                                                         ? parentChildrenMap.get(p.getParentID()) : Lang.t(request, "No registered children yet", "Tiada anak berdaftar lagi");
                                                    String initial = !pName.isEmpty() ? pName.substring(0, 1).toUpperCase() : "P";
                                            %>
                                                <div class="parent-item" 
                                                     data-id="<%= p.getParentID() %>"
                                                     data-name="<%= pName.replace("\"", "&quot;") %>"
                                                     data-email="<%= pEmail.replace("\"", "&quot;") %>"
                                                     data-phone="<%= pPhone.replace("\"", "&quot;") %>"
                                                     data-ic="<%= pIc.replace("\"", "&quot;") %>"
                                                     data-gender="<%= pGender.replace("\"", "&quot;") %>"
                                                     data-address="<%= pAddress.replace("\"", "&quot;") %>"
                                                     data-children="<%= childrenNames.replace("\"", "&quot;") %>"
                                                     onclick="selectExistingParent(this)">
                                                    <div style="display: flex; align-items: center; gap: 12px; min-width: 0;">
                                                        <div class="parent-avatar"><%= initial %></div>
                                                        <div style="min-width: 0;">
                                                            <div style="display: flex; align-items: center; gap: 6px; flex-wrap: wrap;">
                                                                <span style="font-weight: 900; font-size: 0.9rem; color: #2D3436;"><%= pName %></span>
                                                                <span class="badge-registered"><%= Lang.t(request, "REGISTERED", "BERDAFTAR") %></span>
                                                            </div>
                                                            <div style="font-size: 0.75rem; color: #64748B; font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">
                                                                <%= !pEmail.isEmpty() ? pEmail : Lang.t(request, "No email", "Tiada emel") %> &middot; <%= !pPhone.isEmpty() ? pPhone : "-" %>
                                                            </div>
                                                            <div style="font-size: 0.72rem; color: #059669; font-weight: 800; margin-top: 2px;">
                                                                <%= Lang.t(request, "Registered children:", "Anak berdaftar:") %> <%= childrenNames %>
                                                            </div>
                                                        </div>
                                                    </div>
                                                    <button type="button" class="btn-pick-auto"><%= Lang.t(request, "Pick &amp; Auto-fill", "Pilih &amp; Auto-isi") %></button>
                                                </div>
                                            <%  } 
                                               } %>
                                        </div>
                                    </div>
                                </div>
                            </div>
                            
                            <div class="form-row two-cols">
                                <div>
                                    <label class="neo-label">
                                        <%= IconUtil.icon("Mail", "icon-xs") %> <%= Lang.t(request, "Email Address", "Alamat Emel") %>
                                    </label>
                                    <input type="email" name="parentEmail" id="parentEmail" class="neo-input" placeholder="<%= Lang.t(request, "e.g. sarah@example.com", "cth. sarah@example.com") %>">
                                </div>
                                <div>
                                    <label class="neo-label">
                                        <%= IconUtil.icon("Phone", "icon-xs") %> <%= Lang.t(request, "Phone Number", "Nombor Telefon") %>
                                    </label>
                                    <input type="text" name="parentPhone" id="parentPhone" class="neo-input" placeholder="<%= Lang.t(request, "e.g. 0123456789", "cth. 0123456789") %>" required>
                                </div>
                            </div>

                            <div class="form-row two-cols">
                                <div>
                                    <label class="neo-label">
                                        <%= IconUtil.icon("CreditCard", "icon-xs") %> <%= Lang.t(request, "IC Number (Parent)", "No. Kad Pengenalan (Penjaga)") %>
                                    </label>
                                    <input type="text" name="parentIc" id="parentIc" class="neo-input" placeholder="<%= Lang.t(request, "e.g. 890412-10-5234", "cth. 890412-10-5234") %>">
                                </div>
                                <div>
                                    <label class="neo-label"><%= Lang.t(request, "Gender", "Jantina") %></label>
                                    <select name="parentGender" id="parentGender" class="neo-input" style="cursor: pointer;">
                                        <option value="Female"><%= Lang.t(request, "Female", "Perempuan") %></option>
                                        <option value="Male"><%= Lang.t(request, "Male", "Lelaki") %></option>
                                        <option value="Other"><%= Lang.t(request, "Other", "Lain-lain") %></option>
                                    </select>
                                </div>
                            </div>

                            <div class="form-row">
                                <div>
                                    <label class="neo-label">
                                        <%= IconUtil.icon("MapPin", "icon-xs") %> <%= Lang.t(request, "Address", "Alamat") %>
                                    </label>
                                    <input type="text" name="parentAddress" id="parentAddress" class="neo-input" placeholder="<%= Lang.t(request, "e.g. No. 12, Jalan Flora, Presint 3", "cth. No. 12, Jalan Flora, Presint 3") %>">
                                </div>
                            </div>

                            <!-- Sepanduk Info Adik-Beradik (Muncul apabila penjaga sedia ada dipilih) -->
                            <div id="siblingBanner" class="sibling-banner">
                                <%= IconUtil.icon("UserCheck", "icon-sm") %>
                                <span id="siblingBannerText"><%= Lang.t(request, "Sibling registration for the family", "Pendaftaran adik-beradik untuk keluarga") %></span>
                            </div>
                            
                            <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 26px; border-top: 2px solid #E2E8F0; padding-top: 20px; flex-wrap: wrap; gap: 12px;">
                                <span id="step1FooterNote" style="font-size: 0.78rem; color: #64748B; font-weight: 700;">
                                    <%= Lang.t(request, "Please complete the parent details before the next step.", "Sila lengkapkan maklumat penjaga sebelum ke langkah seterusnya.") %>
                                </span>
                                <button type="button" class="btn-neo btn-yellow" onclick="goToStep2()">
                                    <span id="nextStepBtnText"><%= Lang.t(request, "Next", "Seterusnya") %></span>
                                    <%= IconUtil.icon("ArrowRight", "icon-sm") %>
                                </button>
                            </div>
                        </div>

                        <!-- ================= CARD 2: STUDENT ================= -->
                        <div id="card-step2" class="form-card" style="display: none;">
                            <div style="display: flex; justify-content: space-between; align-items: center; border-bottom: 2px solid #E2E8F0; padding-bottom: 12px; margin-bottom: 20px;">
                                <h2 style="margin: 0; font-weight: 900; display: flex; align-items: center; gap: 8px;">
                                    <span><%= Lang.t(request, "Student's Information", "Maklumat Murid") %></span>
                                </h2>
                                <span style="font-size: 0.75rem; font-weight: 800; color: #64748B;"><%= Lang.t(request, "Step 2 of 2", "Langkah 2 daripada 2") %></span>
                            </div>
                            
                            <div class="form-row">
                                <div>
                                    <label class="neo-label"><%= Lang.t(request, "Full Name", "Nama Penuh") %></label>
                                    <input type="text" name="studentName" id="studentName" class="neo-input" placeholder="<%= Lang.t(request, "e.g. Adam Rayyan", "cth. Adam Rayyan") %>" required>
                                </div>
                            </div>
                            
                            <div class="form-row two-cols">
                                <div>
                                    <label class="neo-label"><%= Lang.t(request, "IC Number", "No. Kad Pengenalan") %></label>
                                    <input type="text" name="studentIc" id="studentIc" class="neo-input" placeholder="<%= Lang.t(request, "e.g. 190520-10-6181", "cth. 190520-10-6181") %>">
                                </div>
                                <div>
                                    <label class="neo-label"><%= Lang.t(request, "Gender", "Jantina") %></label>
                                    <select name="studentGender" id="studentGender" class="neo-input" style="cursor: pointer;">
                                        <option value="Boy"><%= Lang.t(request, "Boy", "Lelaki") %></option>
                                        <option value="Girl"><%= Lang.t(request, "Girl", "Perempuan") %></option>
                                    </select>
                                </div>
                            </div>

                            <!-- Baris Age (Button) & Class & Dedicated Teacher (Auto by Age) -->
                            <div class="form-row two-cols" style="align-items: start;">
                                <div>
                                    <label class="neo-label" style="margin-bottom: 10px;"><%= Lang.t(request, "Age (Choose Student Age)", "Umur (Pilih Umur Murid)") %></label>
                                    <div class="age-btn-group">
                                        <%
                                            int[] ages = {4, 5, 6};
                                            for (int a : ages) {
                                                String[] info = ageCohortMap.getOrDefault(a, new String[]{"2", "Kindergarten 5B", "Clara Davis"});
                                                boolean isDefault = (a == defaultAge) && !allFull;
                                                boolean full = isFull(info);
                                        %>
                                            <button type="button"
                                                    class="age-btn <%= isDefault ? "active" : "" %>"
                                                    data-age="<%= a %>"
                                                    data-class-id="<%= info[0] %>"
                                                    data-class-name="<%= info[1] %>"
                                                    data-teacher-name="<%= info[2] %>"
                                                    data-pupils="<%= pupilsOf(info) %>"
                                                    <%= full ? "disabled" : "" %>
                                                    onclick="selectStudentAge(this)">
                                                <%= a %> <%= Lang.t(request, "Years", "Tahun") %>
                                                <% if (full) { %><span class="age-full"><%= Lang.t(request, "FULL", "PENUH") %></span><% } %>
                                            </button>
                                        <% } %>
                                    </div>
                                    <input type="hidden" name="studentAge" id="studentAge" value="<%= defaultAge %>">
                                </div>

                                <div>
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px; gap: 8px;">
                                        <label class="neo-label" style="margin-bottom: 0;"><%= Lang.t(request, "Class &amp; Dedicated Teacher", "Kelas &amp; Guru Kelas") %></label>
                                        <span class="auto-age-badge"><%= Lang.t(request, "AUTO BY AGE", "AUTO IKUT UMUR") %></span>
                                    </div>

                                    <div class="class-locked-card">
                                        <div>
                                            <div id="autoClassDisplay" class="class-locked-title">
                                                <%= defaultCohort[1] %> (<%= defaultAge %> <%= Lang.t(request, "Years", "Tahun") %>)
                                            </div>
                                            <div id="autoTeacherDisplay" class="class-locked-teacher">
                                                <%= Lang.t(request, "Teacher:", "Guru:") %> <%= defaultCohort[2] %>
                                            </div>
                                            <div id="autoSeatDisplay" class="class-seat">
                                                <%= pupilsOf(defaultCohort) %> / <%= ClassDAO.MAX_STUDENTS %> <%= Lang.t(request, "students", "murid") %>
                                            </div>
                                        </div>
                                        <span class="class-lock-icon" title="<%= Lang.t(request, "Set automatically by age", "Ditetapkan secara automatik mengikut umur") %>">
                                            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#64748B" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                                                <rect x="3" y="11" width="18" height="11" rx="2" ry="2"/>
                                                <path d="M7 11V7a5 5 0 0 1 10 0v4"/>
                                            </svg>
                                        </span>
                                    </div>

                                    <input type="hidden" name="studentClass" id="studentClass" value="<%= defaultCohort[1] %>">
                                    <input type="hidden" name="studentClassId" id="studentClassId" value="<%= defaultCohort[0] %>">
                                </div>
                            </div>

                            <% if (allFull) { %>
                                <p class="all-full-note"><%= Lang.t(request, "All classes are full. Ask the admin to add a new class in the Class menu.", "Semua kelas sudah penuh. Minta admin tambah kelas baharu di menu Kelas.") %></p>
                            <% } %>

                            <!-- Kotak Linked Parent (Muncul di Langkah 2 jika memilih penjaga sedia ada) -->
                            <div id="linkedParentBox" class="linked-parent-box">
                                <div style="display: flex; align-items: center; gap: 12px;">
                                    <div style="width: 38px; height: 38px; border-radius: 50%; background: #A7F3D0; border: 2px solid #2D3436; display: flex; align-items: center; justify-content: center; color: #065F46;">
                                        <%= IconUtil.icon("UserCheck", "icon-sm") %>
                                    </div>
                                    <div>
                                        <div style="display: flex; align-items: center; gap: 6px; flex-wrap: wrap;">
                                            <span style="font-size: 10px; font-weight: 900; color: #047857; text-transform: uppercase;"><%= Lang.t(request, "LINKED PARENT", "PENJAGA DIPILIH") %></span>
                                            <span style="background: #D1FAE5; border: 1px solid #10B981; color: #065F46; font-size: 9px; font-weight: 900; padding: 2px 8px; border-radius: 999px;">
                                                <%= Lang.t(request, "SAVED INFO &bull; SIBLING REGISTRATION", "DATA TERSIMPAN &bull; PENDAFTARAN ADIK-BERADIK") %>
                                            </span>
                                        </div>
                                        <div id="linkedParentDetails" style="font-size: 0.85rem; font-weight: 900; color: #2D3436; margin-top: 2px;"></div>
                                        <div id="linkedParentSiblings" style="font-size: 0.75rem; font-weight: 700; color: #059669; margin-top: 2px;"></div>
                                    </div>
                                </div>
                                <button type="button" onclick="goToStep1()" style="background: none; border: none; color: #4F46E5; font-weight: 900; font-size: 0.8rem; cursor: pointer;">
                                    <%= Lang.t(request, "Edit / Change Parent", "Tukar Penjaga") %> &rarr;
                                </button>
                            </div>
                            
							<div style="display: flex; justify-content: flex-end; align-items: center; margin-top: 26px; border-top: 2px solid #E2E8F0; padding-top: 20px; flex-wrap: wrap; gap: 10px;">
							    <div style="display: flex; gap: 10px; margin-left: auto;">
							        <button type="button" class="btn-neo" onclick="resetStudentForm()">
							            <%= IconUtil.icon("RotateCcw", "icon-sm") %>
							            <span><%= Lang.t(request, "Reset", "Set Semula") %></span>
							        </button>
							        <button type="submit" class="btn-neo btn-mint" <%= allFull ? "disabled" : "" %>>
							            <%= IconUtil.icon("CheckCircle", "icon-sm") %>
							            <span><%= Lang.t(request, "Confirm", "Sahkan") %></span>
							        </button>
							    </div>
							</div>
                        </div>
                        
                    </form>
                </div>
            </div>
        </main>
    </div>

    <!-- SCRIPT KAWALAN AUTOCOMPLETE, BUTANG UMUR & LANGKAH PENDAFTARAN -->
    <script>
        function selectStudentAge(btn) {
            document.querySelectorAll('.age-btn').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');

            const age = btn.getAttribute('data-age');
            const classId = btn.getAttribute('data-class-id');
            const className = btn.getAttribute('data-class-name');
            const teacherName = btn.getAttribute('data-teacher-name');

            document.getElementById('studentAge').value = age;
            document.getElementById('studentClass').value = className;
            document.getElementById('studentClassId').value = classId;

            document.getElementById('autoClassDisplay').textContent = className + ' (' + age + ' <%= Lang.t(request, "Years", "Tahun") %>)';
            document.getElementById('autoTeacherDisplay').textContent = '<%= Lang.t(request, "Teacher:", "Guru:") %> ' + teacherName;
            document.getElementById('autoSeatDisplay').textContent = btn.getAttribute('data-pupils') + ' / <%= ClassDAO.MAX_STUDENTS %> <%= Lang.t(request, "students", "murid") %>';
        }

        function filterParentDropdown() {
            const dropdown = document.getElementById('parentDropdown');
            if (document.getElementById('existingParentId').value !== '') {
                dropdown.classList.remove('open');
                return;
            }

            const query = document.getElementById('parentName').value.toLowerCase().trim();
            if (query === '') {
                dropdown.classList.remove('open');
                return;
            }

            const items = document.querySelectorAll('.parent-item');
            let visible = 0;

            items.forEach(item => {
                const name = (item.dataset.name || '').toLowerCase();
                if (name.includes(query)) {
                    item.style.display = 'flex';
                    visible++;
                } else {
                    item.style.display = 'none';
                }
            });

            document.getElementById('visibleParentCount').innerText = visible;

            if (visible > 0) {
                dropdown.classList.add('open');
            } else {
                dropdown.classList.remove('open');
            }
        }

        function selectExistingParent(el) {
            const id = el.dataset.id;
            const name = el.dataset.name;
            const email = el.dataset.email;
            const phone = el.dataset.phone;
            const ic = el.dataset.ic;
            const gender = el.dataset.gender || 'Female';
            const address = el.dataset.address;
            const children = el.dataset.children;

            document.getElementById('existingParentId').value = id;
            document.getElementById('selectedParentChildren').value = children;

            const nameInput = document.getElementById('parentName');
            const emailInput = document.getElementById('parentEmail');
            const phoneInput = document.getElementById('parentPhone');
            const icInput = document.getElementById('parentIc');
            const genderSelect = document.getElementById('parentGender');
            const addressInput = document.getElementById('parentAddress');

            nameInput.value = name;
            emailInput.value = email;
            phoneInput.value = phone;
            icInput.value = ic;
            genderSelect.value = gender;
            addressInput.value = address;

            nameInput.readOnly = true;
            emailInput.readOnly = true;
            phoneInput.readOnly = true;
            icInput.readOnly = true;
            addressInput.readOnly = true;
            genderSelect.classList.add('locked-field');
            genderSelect.style.pointerEvents = 'none';

            document.getElementById('parentDropdown').classList.remove('open');
            document.getElementById('clearParentBtn').style.display = 'flex';
            document.getElementById('selectedBadge').style.display = 'inline-flex';
            document.getElementById('resetParentLink').style.display = 'inline-block';

            document.getElementById('step1-sub').innerText = '<%= Lang.t(request, "Selected:", "Dipilih:") %> ' + name;
            document.getElementById('parentCardHelper').innerText = '<%= Lang.t(request, "Details of a registered parent are read-only here. They can only be changed on the Profile page.", "Segala maklumat penjaga sedia ada menjadi mod baca sahaja. Kemaskini hanya boleh dibuat di bahagian Profile.") %>';
            document.getElementById('siblingBanner').style.display = 'flex';
            document.getElementById('siblingBannerText').innerText = '<%= Lang.t(request, "Sibling registration for the family of", "Pendaftaran adik-beradik untuk keluarga") %> ' + name;
            document.getElementById('step1FooterNote').innerText = '<%= Lang.t(request, "Parent details are complete from the system records.", "Maklumat penjaga sudah lengkap daripada rekod sistem.") %>';
            document.getElementById('nextStepBtnText').innerText = '<%= Lang.t(request, "Skip & Continue", "Teruskan") %>';

            document.getElementById('linkedParentBox').style.display = 'flex';
            document.getElementById('linkedParentDetails').innerText = name + ' (' + (phone || '-') + ')';
            document.getElementById('linkedParentSiblings').innerText = '<%= Lang.t(request, "Siblings already at the kindergarten:", "Adik-beradik sedia ada di tadika:") %> ' + children;
        }

        function clearSelectedParent() {
            document.getElementById('existingParentId').value = '';
            document.getElementById('selectedParentChildren').value = '';

            const nameInput = document.getElementById('parentName');
            const emailInput = document.getElementById('parentEmail');
            const phoneInput = document.getElementById('parentPhone');
            const icInput = document.getElementById('parentIc');
            const genderSelect = document.getElementById('parentGender');
            const addressInput = document.getElementById('parentAddress');

            nameInput.value = '';
            emailInput.value = '';
            phoneInput.value = '';
            icInput.value = '';
            genderSelect.selectedIndex = 0;
            addressInput.value = '';

            nameInput.readOnly = false;
            emailInput.readOnly = false;
            phoneInput.readOnly = false;
            icInput.readOnly = false;
            addressInput.readOnly = false;
            genderSelect.classList.remove('locked-field');
            genderSelect.style.pointerEvents = 'auto';

            document.getElementById('clearParentBtn').style.display = 'none';
            document.getElementById('selectedBadge').style.display = 'none';
            document.getElementById('resetParentLink').style.display = 'none';
            document.getElementById('siblingBanner').style.display = 'none';
            document.getElementById('linkedParentBox').style.display = 'none';
            document.getElementById('parentDropdown').classList.remove('open');

            document.getElementById('step1-sub').innerText = '<%= Lang.t(request, "Step 1: Parent details", "Langkah 1: Maklumat Penjaga") %>';
            document.getElementById('parentCardHelper').innerText = '<%= Lang.t(request, "Type the full name of the parent. If the parent is already registered, choose from the list to fill in the form automatically.", "Taip nama penuh penjaga — jika penjaga sudah berdaftar, pilih daripada senarai untuk isi borang secara automatik.") %>';
            document.getElementById('step1FooterNote').innerText = '<%= Lang.t(request, "Please complete the parent details before the next step.", "Sila lengkapkan maklumat penjaga sebelum ke langkah seterusnya.") %>';
            document.getElementById('nextStepBtnText').innerText = '<%= Lang.t(request, "Next", "Seterusnya") %>';

            nameInput.focus();
        }

        document.addEventListener('click', function(e) {
            if (!e.target.closest('#parentSearchWrapper')) {
                const dropdown = document.getElementById('parentDropdown');
                if (dropdown) dropdown.classList.remove('open');
            }
        });

        function goToStep2() {
            const pName = document.getElementById('parentName').value.trim();
            const pPhone = document.getElementById('parentPhone').value.trim();
            const errorBox = document.getElementById('error-msg');
            const errorText = document.getElementById('error-text');

            if (pName === '' || pPhone === '') {
                errorBox.style.display = 'flex';
                errorText.innerText = '<%= Lang.t(request, "Please enter at least the parent full name and phone number.", "Sila masukkan sekurang-kurangnya Nama Penuh dan Nombor Telefon Penjaga.") %>';
                return;
            }

            errorBox.style.display = 'none';
            document.getElementById('card-step1').style.display = 'none';
            document.getElementById('card-step2').style.display = 'block';
            
            document.getElementById('ind-step1').classList.remove('active');
            document.getElementById('ind-step2').classList.add('active');
        }

        function goToStep1() {
            document.getElementById('error-msg').style.display = 'none';
            document.getElementById('card-step2').style.display = 'none';
            document.getElementById('card-step1').style.display = 'block';
            
            document.getElementById('ind-step2').classList.remove('active');
            document.getElementById('ind-step1').classList.add('active');
        }
        
        function resetStudentForm() {
            document.getElementById('studentName').value = '';
            document.getElementById('studentIc').value = '';
            document.getElementById('studentGender').selectedIndex = 0;

            // Kembalikan pilihan umur kepada pilihan asal
            const defaultBtn = document.querySelector('.age-btn[data-age="<%= defaultAge %>"]:not(:disabled)');
            if (defaultBtn) {
                selectStudentAge(defaultBtn);
            }
        }
    </script>

    <jsp:include page="icons.jsp" />
</body>
</html>