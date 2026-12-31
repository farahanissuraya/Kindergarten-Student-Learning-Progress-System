<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="util.IconUtil"%>

<%!
    // Elak aksara seperti " dan < merosakkan halaman
    private static String h(String s) {
        return s == null ? "" : s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }
%>
<%
    String nextStaffCode = (String) request.getAttribute("nextStaffCode");
    if (nextStaffCode == null) {
        response.sendRedirect(request.getContextPath() + "/TeacherServlet?action=register");
        return;
    }
    String adminBadgeText = (String) request.getAttribute("adminBadgeText");
    if (adminBadgeText == null) {
        adminBadgeText = "ADM-101 · Principal Ward";
    }
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Register Teacher", "Daftar Guru") %> - Keedflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/registerTeacher.css?">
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
            <div class="reg-page-container">

                <!-- PENGEPALA PORTAL PENDAFTARAN GURU + GARIS PUTUS-PUTUS -->
                <div class="reg-top-bar">
                    <div>
                        <span class="reg-kicker-pill"><%= Lang.t(request, "TEACHER REGISTRATION PORTAL", "PORTAL PENDAFTARAN GURU") %></span>
                        <h1 class="reg-main-title"><%= Lang.t(request, "Register Teacher", "Daftar Guru") %></h1>
                    </div>

                    <a href="${pageContext.request.contextPath}/TeacherServlet" class="nb-pill-btn nb-btn-white">
                        <span>&larr; <%= Lang.t(request, "Back to teacher list", "Kembali ke senarai guru") %></span>
                    </a>
                </div>

                <% if (request.getAttribute("icExists") != null) { %>
                    <div style="background: #FFE4E6; color: #9F1239; border: 2.5px solid #2D3436; border-radius: 16px; box-shadow: 4px 4px 0 #2D3436; padding: 12px 18px; margin-bottom: 20px; font-size: 0.85rem; font-weight: 700;">
                        <%= Lang.t(request, "This IC number is already registered to another teacher. Check the IC number, then enter the password again in Step 2.", "No. IC ini sudah didaftarkan untuk guru lain. Semak no. IC, kemudian isi semula kata laluan di Langkah 2.") %>
                    </div>
                <% } %>

                <!-- PENUNJUK 2 LANGKAH (LANGKAH 2 DIKUNCI SEHINGGA LANGKAH 1 SELESAI) -->
                <div class="reg-stepper-grid">
                    <div class="reg-step-tab active" id="stepTab1" onclick="goToStep(1)">
                        <span class="reg-step-circle" id="stepCircle1">1</span>
                        <div>
                            <div class="reg-step-title"><%= Lang.t(request, "Personal details", "Maklumat peribadi") %></div>
                            <div class="reg-step-desc"><%= Lang.t(request, "Step 1: name, contact and address", "Langkah 1: nama, hubungan dan alamat") %></div>
                        </div>
                    </div>

                    <div class="reg-step-tab locked" id="stepTab2" onclick="tryGoToStep2()">
                        <span class="reg-step-circle" id="stepCircle2">2</span>
                        <div>
                            <div class="reg-step-title"><%= Lang.t(request, "Account and staff", "Akaun dan staf") %></div>
                            <div class="reg-step-desc"><%= Lang.t(request, "Step 2: staff ID and password", "Langkah 2: ID staf dan kata laluan") %></div>
                        </div>
                    </div>
                </div>

                <!-- BORANG UTAMA 2 LANGKAH -->
                <form id="registerTeacherForm" action="${pageContext.request.contextPath}/TeacherServlet" method="POST" onsubmit="return validateStep2BeforeSubmit()">
                    <input type="hidden" name="action" value="registerTeacher">

                    <!-- ==================== LANGKAH 1: MAKLUMAT PERIBADI GURU ==================== -->
                    <div class="reg-card" id="stepPanel1">
                        <div class="reg-card-head">
                            <div class="reg-card-title-row">
                                <%= IconUtil.icon("Users", "icon-sm") %>
                                <h2><%= Lang.t(request, "Teacher personal details", "Maklumat peribadi guru") %></h2>
                            </div>
                            <span class="reg-step-counter"><%= Lang.t(request, "Step 1 of 2", "Langkah 1 daripada 2") %></span>
                        </div>
                        <p class="reg-card-sub"><%= Lang.t(request, "Enter the details as shown on the identity card. All fields are required.", "Masukkan maklumat guru seperti dalam kad pengenalan. Semua medan wajib diisi.") %></p>

                        <div class="reg-field-group">
                            <label for="teacherName">
                                <%= IconUtil.icon("User", "icon-xs") %> <%= Lang.t(request, "Full name", "Nama penuh") %>
                            </label>
                            <input type="text" id="teacherName" name="teacherName" class="reg-pill-input" value="<%= h(request.getParameter("teacherName")) %>"
                                   placeholder="<%= Lang.t(request, "e.g.", "cth.") %> Nur Aina Binti Rahman" oninput="checkStep1Status()" required>
                        </div>

                        <div class="reg-grid-2">
                            <div class="reg-field-group">
                                <label for="teacherIC">
                                    <%= IconUtil.icon("CreditCard", "icon-xs") %> <%= Lang.t(request, "IC number", "No. kad pengenalan (IC)") %>
                                </label>
                                <input type="text" id="teacherIC" name="teacherIC" class="reg-pill-input" value="<%= h(request.getParameter("teacherIC")) %>" maxlength="20"
                                       placeholder="<%= Lang.t(request, "e.g.", "cth.") %> 900512-10-5678" oninput="checkStep1Status()" required>
                                <div class="reg-field-hint"><%= Lang.t(request, "Format example:", "Contoh format:") %> 900512-10-5678</div>
                            </div>

                            <div class="reg-field-group">
                                <label for="teacherPhoneNumber">
                                    <%= IconUtil.icon("Phone", "icon-xs") %> <%= Lang.t(request, "Phone number", "No. telefon") %>
                                </label>
                                <input type="text" id="teacherPhoneNumber" name="teacherPhoneNumber" class="reg-pill-input" value="<%= h(request.getParameter("teacherPhoneNumber")) %>"
                                       placeholder="<%= Lang.t(request, "e.g.", "cth.") %> 0123456789" oninput="checkStep1Status()" required>
                                <div class="reg-field-hint"><%= Lang.t(request, "Numbers only, no spaces", "Nombor sahaja, tanpa jarak") %></div>
                            </div>
                        </div>

                        <div class="reg-field-group">
                            <label for="teacherEmail">
                                <%= IconUtil.icon("Mail", "icon-xs") %> <%= Lang.t(request, "Email address", "Alamat emel") %>
                            </label>
                            <input type="email" id="teacherEmail" name="teacherEmail" class="reg-pill-input" value="<%= h(request.getParameter("teacherEmail")) %>"
                                   placeholder="<%= Lang.t(request, "e.g.", "cth.") %> nuraina@example.com" oninput="checkStep1Status()" required>
                            <div class="reg-field-hint"><%= Lang.t(request, "The teacher also uses this email to log in", "Emel ini juga digunakan untuk log masuk guru") %></div>
                        </div>

                        <div class="reg-field-group" style="margin-bottom: 0;">
                            <label for="teacherAddress">
                                <%= IconUtil.icon("MapPin", "icon-xs") %> <%= Lang.t(request, "Address", "Alamat") %>
                            </label>
                            <input type="text" id="teacherAddress" name="teacherAddress" class="reg-pill-input" value="<%= h(request.getParameter("teacherAddress")) %>" maxlength="255"
                                   placeholder="<%= Lang.t(request, "e.g.", "cth.") %> No. 8, Jalan Melur, Taman Bukit Indah" oninput="checkStep1Status()" required>
                        </div>

                        <div class="reg-card-footer">
                            <span class="reg-footer-note" id="step1ValidationMsg"><%= Lang.t(request, "Fill in the 5 fields above to go to the next step.", "Lengkapkan 5 medan di atas untuk ke langkah seterusnya.") %></span>
                            <button type="button" id="btnNextStep" class="nb-pill-btn nb-btn-white" onclick="tryGoToStep2()" disabled>
                                <span><%= Lang.t(request, "Next", "Seterusnya") %> &rarr;</span>
                            </button>
                        </div>
                    </div>

                    <!-- ==================== LANGKAH 2: AKAUN DAN STAF ==================== -->
                    <div class="reg-card" id="stepPanel2" style="display: none;">
                        <div class="reg-card-head">
                            <div class="reg-card-title-row">
                                <%= IconUtil.icon("KeyRound", "icon-sm") %>
                                <h2><%= Lang.t(request, "Account and staff", "Akaun dan staf") %></h2>
                            </div>
                            <span class="reg-step-counter"><%= Lang.t(request, "Step 2 of 2", "Langkah 2 daripada 2") %></span>
                        </div>
                        <p class="reg-card-sub"><%= Lang.t(request, "Set the staff ID and first password. The teacher can change the password after the first login.", "Tetapkan ID staf dan kata laluan awal. Guru boleh menukar kata laluan selepas log masuk pertama.") %></p>

                        <!-- KOTAK RINGKASAN LANGKAH 1 -->
                        <div class="reg-summary-box">
                            <div class="reg-summary-top">
                                <span class="reg-summary-heading"><%= Lang.t(request, "Step 1 summary", "Ringkasan langkah 1") %></span>
                                <button type="button" class="reg-edit-pill" onclick="goToStep(1)"><%= Lang.t(request, "Edit", "Ubah") %></button>
                            </div>

                            <div class="reg-summary-grid">
                                <div>
                                    <div class="reg-sum-label"><%= Lang.t(request, "NAME", "NAMA") %></div>
                                    <div class="reg-sum-val" id="sumName">-</div>
                                </div>
                                <div>
                                    <div class="reg-sum-label"><%= Lang.t(request, "IC NO.", "NO. IC") %></div>
                                    <div class="reg-sum-val" id="sumIC">-</div>
                                </div>
                                <div>
                                    <div class="reg-sum-label"><%= Lang.t(request, "PHONE", "TELEFON") %></div>
                                    <div class="reg-sum-val" id="sumPhone">-</div>
                                </div>
                                <div>
                                    <div class="reg-sum-label"><%= Lang.t(request, "EMAIL", "EMEL") %></div>
                                    <div class="reg-sum-val" id="sumEmail">-</div>
                                </div>
                                <div style="grid-column: 1 / -1;">
                                    <div class="reg-sum-label"><%= Lang.t(request, "ADDRESS", "ALAMAT") %></div>
                                    <div class="reg-sum-val" id="sumAddress">-</div>
                                </div>
                            </div>
                        </div>

                        <!-- ID STAF -->
                        <div class="reg-field-group">
                            <label for="staffCode">
                                <%= IconUtil.icon("BadgeCheck", "icon-xs") %> <%= Lang.t(request, "Staff ID", "ID staf") %>
                            </label>
                            <input type="text" id="staffCode" name="staffCode" class="reg-pill-input"
                                   value="<%= nextStaffCode %>" readonly>
                            <div class="reg-field-hint"><%= Lang.t(request, "Employee ID given by the school", "ID pekerja yang diberi sekolah") %></div>
                        </div>

                        <!-- KATA LALUAN AWAL & SAHKAN KATA LALUAN -->
                        <div class="reg-grid-2">
                            <div class="reg-field-group">
                                <label for="teacherPassword">
                                    <%= IconUtil.icon("Lock", "icon-xs") %> <%= Lang.t(request, "First password", "Kata laluan awal") %>
                                </label>
                                <div class="reg-pass-wrap">
                                    <input type="password" id="teacherPassword" name="teacherPassword" class="reg-pill-input"
                                           placeholder="<%= Lang.t(request, "Minimum 6 characters", "Minimum 6 aksara") %>" oninput="evaluatePassword()" required>
                                    <button type="button" class="reg-eye-btn" onclick="togglePassVisibility('teacherPassword')" aria-label="<%= Lang.t(request, "Show password", "Lihat kata laluan") %>">
                                        <%= IconUtil.icon("Eye", "icon-xs") %>
                                    </button>
                                </div>
                            </div>

                            <div class="reg-field-group">
                                <label for="confirmPassword">
                                    <%= IconUtil.icon("Lock", "icon-xs") %> <%= Lang.t(request, "Confirm password", "Sahkan kata laluan") %>
                                </label>
                                <div class="reg-pass-wrap">
                                    <input type="password" id="confirmPassword" class="reg-pill-input"
                                           placeholder="<%= Lang.t(request, "Repeat the password", "Ulang kata laluan") %>" oninput="evaluatePassword()" required>
                                    <button type="button" class="reg-eye-btn" onclick="togglePassVisibility('confirmPassword')" aria-label="<%= Lang.t(request, "Show password", "Lihat kata laluan") %>">
                                        <%= IconUtil.icon("Eye", "icon-xs") %>
                                    </button>
                                </div>
                            </div>
                        </div>

                        <!-- PENUNJUK KEKUATAN & PADANAN KATA LALUAN -->
                        <div class="reg-pass-meter-row">
                            <div class="reg-bars">
                                <span class="reg-bar" id="pBar1"></span>
                                <span class="reg-bar" id="pBar2"></span>
                                <span class="reg-bar" id="pBar3"></span>
                                <span class="reg-bar" id="pBar4"></span>
                            </div>
                            <span class="reg-strength-text" id="strengthLabel"><%= Lang.t(request, "Enter the first password.", "Masukkan kata laluan awal.") %></span>
                            <span class="reg-match-badge" id="matchBadge" style="display: none;"><%= Lang.t(request, "PASSWORDS MATCH", "KATA LALUAN SEPADAN") %></span>
                        </div>

                        <!-- KOTAK PUTUS-PUTUS: DIJANA OLEH SISTEM -->
                        <div class="reg-system-box">
                            <div class="reg-system-kicker"><%= Lang.t(request, "GENERATED BY THE SYSTEM", "DIJANA OLEH SISTEM") %></div>
                            <div class="reg-grid-2">
                                <div>
                                    <label class="reg-sys-label">
                                        <%= IconUtil.icon("BadgeCheck", "icon-xs") %> <%= Lang.t(request, "Teacher ID", "ID guru") %>
                                    </label>
                                    <div class="reg-sys-readonly"><%= Lang.t(request, "Generated after saving", "Dijana selepas disimpan") %></div>
                                </div>
                                <div>
                                    <label class="reg-sys-label">
                                        <%= IconUtil.icon("ShieldCheck", "icon-xs") %> <%= Lang.t(request, "Registered by (admin ID)", "Didaftarkan oleh (ID admin)") %>
                                    </label>
                                    <div class="reg-sys-readonly"><%= adminBadgeText %></div>
                                </div>
                            </div>
                        </div>

                        <div class="reg-card-footer">
                            <button type="button" class="nb-pill-btn nb-btn-white" onclick="goToStep(1)">
                                <span>&larr; <%= Lang.t(request, "Back", "Kembali") %></span>
                            </button>

                            <button type="submit" id="btnSubmitTeacher" class="nb-pill-btn nb-btn-yellow" disabled>
                                <span><%= Lang.t(request, "Register teacher", "Daftar guru") %> &#10003;</span>
                            </button>
                        </div>
                    </div>

                </form>
            </div>
        </div>
    </main>
</div>

<script>
    function isStep1Complete() {
        const name = document.getElementById('teacherName').value.trim();
        const ic = document.getElementById('teacherIC').value.trim();
        const phone = document.getElementById('teacherPhoneNumber').value.trim();
        const emailInput = document.getElementById('teacherEmail');
        const email = emailInput.value.trim();
        const address = document.getElementById('teacherAddress').value.trim();

        return Boolean(name && ic && phone && email && emailInput.checkValidity() && address);
    }

    function checkStep1Status() {
        const tab2 = document.getElementById('stepTab2');
        const btnNext = document.getElementById('btnNextStep');
        const msgEl = document.getElementById('step1ValidationMsg');
        const ready = isStep1Complete();

        btnNext.disabled = !ready;

        if (ready) {
            tab2.classList.remove('locked');
            msgEl.textContent = '<%= Lang.t(request, "All details are complete. Click Next to go to Step 2.", "Semua maklumat lengkap. Klik Seterusnya untuk ke Langkah 2.") %>';
            msgEl.style.color = '#059669';
        } else {
            tab2.classList.add('locked');
            msgEl.textContent = '<%= Lang.t(request, "Fill in the 5 fields above to go to the next step.", "Lengkapkan 5 medan di atas untuk ke langkah seterusnya.") %>';
            msgEl.style.color = '#64748B';
        }
    }

    function tryGoToStep2() {
        if (!isStep1Complete()) {
            const msgEl = document.getElementById('step1ValidationMsg');
            msgEl.textContent = '<%= Lang.t(request, "Please fill in all 5 fields above correctly before Step 2.", "Sila lengkapkan semua 5 medan di atas dengan sah sebelum ke Langkah 2.") %>';
            msgEl.style.color = '#DC2626';
            return;
        }

        document.getElementById('sumName').textContent = document.getElementById('teacherName').value.trim();
        document.getElementById('sumIC').textContent = document.getElementById('teacherIC').value.trim();
        document.getElementById('sumPhone').textContent = document.getElementById('teacherPhoneNumber').value.trim();
        document.getElementById('sumEmail').textContent = document.getElementById('teacherEmail').value.trim();
        document.getElementById('sumAddress').textContent = document.getElementById('teacherAddress').value.trim();

        goToStep(2);
    }

    function goToStep(step) {
        const panel1 = document.getElementById('stepPanel1');
        const panel2 = document.getElementById('stepPanel2');
        const tab1 = document.getElementById('stepTab1');
        const tab2 = document.getElementById('stepTab2');
        const circle1 = document.getElementById('stepCircle1');
        const circle2 = document.getElementById('stepCircle2');

        if (step === 1) {
            panel1.style.display = 'block';
            panel2.style.display = 'none';

            tab1.className = 'reg-step-tab active';
            circle1.innerHTML = '1';

            tab2.className = isStep1Complete() ? 'reg-step-tab' : 'reg-step-tab locked';
            circle2.innerHTML = '2';
        } else {
            panel1.style.display = 'none';
            panel2.style.display = 'block';

            tab1.className = 'reg-step-tab done';
            circle1.innerHTML = '&#10003;';

            tab2.className = 'reg-step-tab active';
            circle2.innerHTML = '2';
        }
    }

    function togglePassVisibility(inputId) {
        const input = document.getElementById(inputId);
        input.type = (input.type === 'password') ? 'text' : 'password';
    }

    function evaluatePassword() {
        const pass = document.getElementById('teacherPassword').value;
        const confirm = document.getElementById('confirmPassword').value;
        const btnSubmit = document.getElementById('btnSubmitTeacher');
        const bars = [
            document.getElementById('pBar1'),
            document.getElementById('pBar2'),
            document.getElementById('pBar3'),
            document.getElementById('pBar4')
        ];
        const strengthLabel = document.getElementById('strengthLabel');
        const matchBadge = document.getElementById('matchBadge');

        let score = 0;
        if (pass.length >= 6) score++;
        if (pass.length >= 8) score++;
        if (/[A-Z]/.test(pass) || /[0-9]/.test(pass)) score++;
        if (/[^A-Za-z0-9]/.test(pass)) score++;

        const colors = ['#5EEAD4', '#FACC15', '#FACC15', '#34D399'];
        bars.forEach((b, idx) => {
            b.style.backgroundColor = idx < score ? colors[Math.min(score - 1, 3)] : '#FFFFFF';
        });

        if (pass.length === 0) {
            strengthLabel.innerHTML = '<%= Lang.t(request, "Enter the first password.", "Masukkan kata laluan awal.") %>';
        } else if (score <= 1) {
            strengthLabel.innerHTML = '<strong><%= Lang.t(request, "Weak.", "Lemah.") %></strong> <%= Lang.t(request, "Use at least 6 characters.", "Gunakan sekurang-kurangnya 6 aksara.") %>';
        } else if (score <= 3) {
            strengthLabel.innerHTML = '<strong><%= Lang.t(request, "Medium.", "Sederhana.") %></strong> <%= Lang.t(request, "Add a symbol to make it stronger.", "Tambah simbol untuk lebih kuat.") %>';
        } else {
            strengthLabel.innerHTML = '<strong><%= Lang.t(request, "Strong.", "Kuat.") %></strong> <%= Lang.t(request, "The password is safe.", "Kata laluan selamat.") %>';
        }

        const isMatch = (pass.length >= 4 && pass === confirm);
        btnSubmit.disabled = !isMatch;

        if (confirm.length > 0) {
            matchBadge.style.display = 'inline-flex';
            if (pass === confirm) {
                matchBadge.textContent = '<%= Lang.t(request, "PASSWORDS MATCH", "KATA LALUAN SEPADAN") %>';
                matchBadge.className = 'reg-match-badge match-ok';
            } else {
                matchBadge.textContent = '<%= Lang.t(request, "DO NOT MATCH", "TIDAK SEPADAN") %>';
                matchBadge.className = 'reg-match-badge match-err';
            }
        } else {
            matchBadge.style.display = 'none';
        }
    }

    function validateStep2BeforeSubmit() {
        const pass = document.getElementById('teacherPassword').value;
        const confirm = document.getElementById('confirmPassword').value;
        if (pass.length < 4 || pass !== confirm) {
            return false;
        }
        return true;
    }

    // Semak status awal semasa halaman dimuatkan
    document.addEventListener('DOMContentLoaded', checkStep1Status);
</script>

<jsp:include page="icons.jsp" />
</body>
</html>