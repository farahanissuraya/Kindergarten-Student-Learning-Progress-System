<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%
    String selectedRole = request.getParameter("role");
    if (selectedRole == null || selectedRole.isBlank()) {
        selectedRole = "Parent";
    }
    String roleLower = selectedRole.trim().toLowerCase();

    String enteredEmail = request.getParameter("email");
    if (enteredEmail == null) {
        enteredEmail = "";
    }

    String error = request.getParameter("error");
    String errorMessage = (String) request.getAttribute("errorMessage");
    String successMessage = (String) request.getAttribute("successMessage");

    String displayError = "";
    if (error != null && !error.isBlank()) {
        displayError = error;
    } else if (errorMessage != null && !errorMessage.isBlank()) {
        displayError = errorMessage;
    }

    String badgeText = Lang.t(request, "Parent Platform", "Platform Ibu Bapa");
    String platClass = "plat parent";
    String leadText = Lang.t(request, "Follow your child's progress, photo evidence and reports.", "Lihat perkembangan, bukti bergambar dan laporan anak anda.");
    if ("teacher".equals(roleLower)) {
        badgeText = Lang.t(request, "Teacher Platform", "Platform Guru");
        platClass = "plat teacher";
        leadText = Lang.t(request, "Record Reading, Writing & Counting assessments and send monthly reports.", "Isi penilaian Membaca, Menulis & Mengira dan hantar laporan bulanan.");
    } else if ("admin".equals(roleLower)) {
        badgeText = Lang.t(request, "Admin Platform", "Platform Pentadbir");
        platClass = "plat admin";
        leadText = Lang.t(request, "Manage students, teachers, classes and the whole Keedflix Centre system.", "Urus rekod murid, guru, kelas dan keseluruhan sistem Keedflix Centre.");
    }
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">
  <title>Keedflix Centre - <%= Lang.t(request, "Sign In", "Log Masuk") %></title>
  <%-- Ikon tab browser: blok huruf K --%>
  <link rel="icon" type="image/svg+xml" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 64'%3E%3Crect x='3' y='3' width='58' height='58' rx='14' fill='%23F2545B' stroke='%232D3436' stroke-width='4'/%3E%3Cpath d='M22 16v32M43 17 24 33l19 15' fill='none' stroke='%23fff' stroke-width='9' stroke-linecap='round' stroke-linejoin='round'/%3E%3C/svg%3E">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fredoka:wght@600;700&family=Plus+Jakarta+Sans:wght@500;600;700;800&display=swap">
  <link rel="stylesheet" href="${pageContext.request.contextPath}/css/login.css?v=5">
</head>
<body>

  <div class="scene" id="scene" aria-hidden="true">

    <div class="st" style="left:5vw;top:13vh;--k:16"><div class="tile fl" style="--c:var(--pink-d);--r:-8deg;--d:5s;--dl:-1s">A</div></div>
    <div class="st hm" style="left:13vw;top:58vh;--k:22"><div class="tile fl" style="--c:#7DB8FF;--r:7deg;--d:6s;--dl:-2.4s">B</div></div>
    <div class="st hm" style="left:3vw;top:38vh;--k:12"><div class="tile fl" style="--c:var(--yellow);--r:-5deg;--d:4.6s;--dl:-.4s">C</div></div>

    <div class="st" style="right:6vw;top:18vh;--k:16"><div class="tile fl" style="--c:var(--teal);--r:8deg;--d:5.4s;--dl:-1.6s">1</div></div>
    <div class="st hm" style="right:12vw;top:64vh;--k:22"><div class="tile fl" style="--c:#FF9F5A;--r:-7deg;--d:6.2s;--dl:-3s">2</div></div>
    <div class="st hm" style="right:3vw;top:42vh;--k:12"><div class="tile fl" style="--c:#B79CFF;--r:5deg;--d:4.8s;--dl:-.8s">3</div></div>

    <div class="st hm" style="left:19vw;top:24vh;--k:26">
      <div class="sv fl" style="--w:150px;--r:7deg;--d:6.5s;--dl:-2s">
        <svg viewBox="0 0 124 40" style="transform:rotate(-24deg)">
          <polygon class="o" points="22,8 3,20 22,32" fill="#F5D7A8"/>
          <polygon points="9,16.5 3,20 9,23.5" fill="#23272F"/>
          <rect class="o" x="22" y="8" width="74" height="24" fill="#FFCF33"/>
          <path d="M22 20 H96" stroke="#23272F" stroke-width="2.5" opacity=".35"/>
          <rect class="o" x="96" y="8" width="12" height="24" fill="#C9CED6"/>
          <path class="o" d="M108 8 h5 a12 12 0 0 1 0 24 h-5z" fill="#FF8FAB"/>
        </svg>
      </div>
    </div>

    <div class="st hm" style="left:11vw;top:76vh;--k:18">
      <div class="sv fl" style="--w:34px;--r:9deg;--d:5.2s;--dl:-1.2s">
        <svg viewBox="0 0 50 112" style="transform:rotate(18deg)">
          <polygon class="o" points="10,30 25,5 40,30" fill="#F2545B"/>
          <rect class="o" x="10" y="30" width="30" height="76" rx="3" fill="#F2545B"/>
          <rect x="10" y="52" width="30" height="30" fill="#FFE9E9" stroke="#23272F" stroke-width="3"/>
          <path d="M17 62 h16 M17 72 h12" stroke="#23272F" stroke-width="3" stroke-linecap="round"/>
        </svg>
      </div>
    </div>

    <div class="st" style="left:30vw;top:7vh;--k:30">
      <div class="sv fl pop" style="--w:46px;--r:14deg;--d:3.6s;--dl:-.6s">
        <svg viewBox="0 0 60 56"><path class="o" d="M30 4 L37.500 20.500 L55.500 22.500 L42 34.500 L46 52 L30 43 L14 52 L18 34.500 L4.500 22.500 L22.500 20.500Z" fill="#FFCF33"/></svg>
      </div>
    </div>
    <div class="st hm" style="right:27vw;top:10vh;--k:24">
      <div class="sv fl pop" style="--w:34px;--r:-16deg;--d:4.2s;--dl:-1.8s">
        <svg viewBox="0 0 60 56"><path class="o" d="M30 4 L37.500 20.500 L55.500 22.500 L42 34.500 L46 52 L30 43 L14 52 L18 34.500 L4.500 22.500 L22.500 20.500Z" fill="#5FDCCB"/></svg>
      </div>
    </div>
    <div class="st hm" style="right:22vw;top:78vh;--k:28">
      <div class="sv fl pop" style="--w:40px;--r:12deg;--d:3.9s;--dl:-2.6s">
        <svg viewBox="0 0 60 56"><path class="o" d="M30 4 L37.500 20.500 L55.500 22.500 L42 34.500 L46 52 L30 43 L14 52 L18 34.500 L4.500 22.500 L22.500 20.500Z" fill="#FF8FAB"/></svg>
      </div>
    </div>

    <div class="st hm" style="left:26vw;top:74vh;--k:20">
      <div class="sv fl pop" style="--w:54px;--r:8deg;--d:3.4s;--dl:-1s">
        <svg viewBox="0 0 60 56"><path class="o" d="M30 52 C6 34 2 20 8 12 C14 4 26 6 30 16 C34 6 46 4 52 12 C58 20 54 34 30 52Z" fill="#FF8FAB"/><path d="M14 16 q3 -5 8 -4" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/></svg>
      </div>
    </div>

    <div class="st hm" style="right:15vw;top:38vh;--k:24">
      <div class="sv fl" style="--w:112px;--r:-6deg;--d:6.8s;--dl:-.2s">
        <svg viewBox="0 0 110 72" style="transform:rotate(8deg)">
          <rect class="o" x="2" y="6" width="106" height="60" rx="7" fill="#2EC4B6"/>
          <path class="o3" d="M12 14 Q33 8 55 18 V58 Q33 48 12 54Z" fill="#fff"/>
          <path class="o3" d="M98 14 Q77 8 55 18 V58 Q77 48 98 54Z" fill="#fff"/>
          <path d="M20 28 Q33 24 46 30 M20 38 Q33 34 46 40 M64 30 Q77 24 90 28 M64 40 Q77 34 90 38" fill="none" stroke="#23272F" stroke-width="3" stroke-linecap="round" opacity=".4"/>
        </svg>
      </div>
    </div>

    <div class="st hm" style="right:7vw;top:84vh;--k:14">
      <div class="sv fl" style="--w:130px;--r:5deg;--d:5.6s;--dl:-2.2s">
        <svg viewBox="0 0 150 36" style="transform:rotate(-14deg)">
          <rect class="o" x="2" y="4" width="146" height="28" rx="5" fill="#8EE0A8"/>
          <path d="M22 4 v11 M42 4 v15 M62 4 v11 M82 4 v15 M102 4 v11 M122 4 v15" stroke="#23272F" stroke-width="3" stroke-linecap="round"/>
        </svg>
      </div>
    </div>

    <div class="st plane">
      <div class="sv fl" style="--w:84px;--r:5deg;--d:4s">
        <svg viewBox="0 0 90 60">
          <path class="o" d="M4 28 L86 4 L56 56 L42 36Z" fill="#fff"/>
          <path d="M42 36 L86 4 L40 52Z" fill="#BFE3FF" stroke="#23272F" stroke-width="3" stroke-linejoin="round"/>
        </svg>
      </div>
    </div>

    <%-- Kapal terbang kedua: kanan ke kiri --%>
    <div class="st plane back">
      <div class="sv fl" style="--w:72px;--r:5deg;--d:4.6s;--dl:-1.5s">
        <svg viewBox="0 0 90 60">
          <g transform="matrix(-1 0 0 1 90 0)">
            <path class="o" d="M4 28 L86 4 L56 56 L42 36Z" fill="#fff"/>
            <path d="M42 36 L86 4 L40 52Z" fill="#FFC9D6" stroke="#23272F" stroke-width="3" stroke-linejoin="round"/>
          </g>
        </svg>
      </div>
    </div>

    <div class="st hm" style="left:36vw;top:1.5vh;--k:10;width:160px">
      <svg viewBox="0 0 200 44" style="display:block;width:100%;overflow:visible">
        <path class="sq" pathLength="1" style="--c:#23272F;--dl:0s" d="M6 30 Q26 6 46 30 T86 30 T126 30 T166 30 T194 30"/>
      </svg>
    </div>
    <div class="st hm" style="right:36vw;top:87vh;--k:10;width:160px">
      <svg viewBox="0 0 200 44" style="display:block;width:100%;overflow:visible">
        <path class="sq" pathLength="1" style="--c:#2EC4B6;--dl:-2s" d="M6 30 Q26 6 46 30 T86 30 T126 30 T166 30 T194 30"/>
      </svg>
    </div>

    <div class="ticker"><div class="track" id="track"></div></div>
  </div>

  <%-- Pilihan bahasa: BM / EN --%>
  <nav class="lang-switch" aria-label="<%= Lang.t(request, "Language", "Bahasa") %>">
    <a href="${pageContext.request.contextPath}/LanguageServlet?lang=ms" title="Bahasa Melayu" lang="ms"
       class="<%= Lang.isMalay(request) ? "is-on" : "" %>">BM</a>
    <a href="${pageContext.request.contextPath}/LanguageServlet?lang=en" title="English" lang="en"
       class="<%= Lang.isMalay(request) ? "" : "is-on" %>">EN</a>
  </nav>

  <main class="stage">
    <form class="card <%= (!displayError.isEmpty()) ? "shake" : "" %>"
          id="card"
          action="${pageContext.request.contextPath}/LoginServlet"
          method="POST"
          novalidate>
      <input type="hidden" name="action" value="login">

      <div class="logo" role="img" aria-label="Keedflix Centre">
        <div class="lrow">
          <i class="lt" style="--c:#F2545B;--r:-7deg;--dl:0s">k</i><i class="lt" style="--c:#FFB020;--r:5deg;--dl:.15s">e</i><i class="lt" style="--c:#34C77B;--r:-4deg;--dl:.3s">e</i><i class="lt" style="--c:#F2545B;--r:6deg;--dl:.45s">d</i>
        </div>
        <div class="lrow two">
          <i class="lt" style="--c:#1E9BEA;--r:5deg;--dl:.6s">f</i><i class="lt" style="--c:#8B5CF6;--r:-6deg;--dl:.75s">l</i><i class="lt" style="--c:#F472B6;--r:4deg;--dl:.9s">i</i><i class="lt" style="--c:#14B8A6;--r:-5deg;--dl:1.05s">x</i>
        </div>
      </div>

      <div class="<%= platClass %>" id="plat">
        <svg class="i-p" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M20.800 4.600a5.500 5.500 0 0 0-7.800 0L12 5.700l-1-1.100a5.500 5.500 0 0 0-7.800 7.800l1 1.100L12 21l7.800-7.500 1-1.100a5.500 5.500 0 0 0 0-7.800z"/></svg>
        <svg class="i-t" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.500 3.500a2.120 2.120 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg>
        <svg class="i-a" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2 4 5v6c0 5.55 3.84 10.74 8 12 4.16-1.26 8-6.45 8-12V5l-8-3z"/></svg>
        <span id="plat-t"><%= badgeText %></span>
      </div>

      <h1>Keedflix Centre</h1>
      <p class="lead" id="lead"><%= leadText %></p>

      <fieldset>
        <legend class="sr"><%= Lang.t(request, "I am signing in as", "Saya log masuk sebagai") %></legend>
        <div class="pills">
          <label class="pill">
            <input type="radio" name="role" value="Parent" <%= "parent".equals(roleLower) ? "checked" : "" %>>
            <span><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M20.800 4.600a5.500 5.500 0 0 0-7.800 0L12 5.700l-1-1.100a5.500 5.500 0 0 0-7.800 7.800l1 1.100L12 21l7.800-7.500 1-1.100a5.500 5.500 0 0 0 0-7.800z"/></svg><%= Lang.t(request, "Parent", "Ibu Bapa") %></span>
          </label>
          <label class="pill">
            <input type="radio" name="role" value="Teacher" <%= "teacher".equals(roleLower) ? "checked" : "" %>>
            <span><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.500 3.500a2.120 2.120 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg><%= Lang.t(request, "Teacher", "Guru") %></span>
          </label>
          <label class="pill">
            <input type="radio" name="role" value="Admin" <%= "admin".equals(roleLower) ? "checked" : "" %>>
            <span><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2 4 5v6c0 5.55 3.84 10.74 8 12 4.16-1.26 8-6.45 8-12V5l-8-3z"/></svg><%= Lang.t(request, "Admin", "Pentadbir") %></span>
          </label>
        </div>
      </fieldset>

      <div class="field" id="f-user">
        <label for="email"><%= Lang.t(request, "Email Address", "Alamat E-mel") %></label>
        <div class="control">
          <svg class="lead-i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="3"/><path d="m3.500 7.500 8.500 6 8.500-6"/></svg>
          <input type="email" id="email" name="email" autocomplete="username" inputmode="email"
                 value="<%= enteredEmail %>" placeholder="<%= Lang.t(request, "e.g.", "cth.") %> name@keedflix.com" required>
        </div>
      </div>

      <div class="field" id="f-pass">
        <label for="password"><%= Lang.t(request, "Password", "Kata Laluan") %></label>
        <div class="control has-btn">
          <svg class="lead-i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="11" width="16" height="10" rx="3"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>
          <input type="password" id="password" name="password" autocomplete="current-password" placeholder="<%= Lang.t(request, "Enter your password", "Masukkan kata laluan") %>" required>
          <button type="button" class="peek" id="toggle" aria-pressed="false" aria-controls="password"><%= Lang.t(request, "Show", "Tunjuk") %></button>
        </div>
      </div>

      <div class="row">
        <button type="button" class="link-btn" onclick="openForgotPasswordModal()"><%= Lang.t(request, "Forgot Password?", "Lupa Kata Laluan?") %></button>
      </div>

      <% if (successMessage != null && !successMessage.isBlank()) { %>
        <div class="msg ok" id="msg" role="status" aria-live="polite">
          <span class="mi" id="mi">
            <svg viewBox="0 0 24 24" fill="none" stroke="#23272F" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="m8 12 3 3 5-6"/></svg>
          </span>
          <p id="mt"><%= successMessage %></p>
        </div>
      <% } else { %>
        <div class="msg err" id="msg" role="status" aria-live="polite" <%= displayError.isEmpty() ? "hidden" : "" %>>
          <span class="mi" id="mi">
            <svg viewBox="0 0 24 24" fill="none" stroke="#23272F" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M10.300 3.900 1.800 18a2 2 0 0 0 1.700 3h17a2 2 0 0 0 1.700-3L13.700 3.900a2 2 0 0 0-3.400 0z"/><path d="M12 9v4M12 17h.01"/></svg>
          </span>
          <p id="mt"><%= displayError %></p>
        </div>
      <% } %>

      <button type="submit" class="go" id="go">
        <span id="go-t"><%= Lang.t(request, "Sign in", "Log masuk") %></span>
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
      </button>

    </form>
    <p class="copy">Keedflix Centre &middot; 2026</p>
  </main>

  <%-- MODAL FORGOT PASSWORD --%>
  <div id="forgotPasswordModal" class="modal-overlay">
    <div class="modal-card">
      <div class="modal-header">
        <h3><%= Lang.t(request, "Reset Your Password", "Set Semula Kata Laluan") %></h3>
        <button type="button" class="close-btn" onclick="closeForgotPasswordModal()">&times;</button>
      </div>

      <form action="${pageContext.request.contextPath}/LoginServlet" method="POST">
        <input type="hidden" name="action" value="resetPassword">

        <p class="modal-desc">
          <%= Lang.t(request, "Enter the email address associated with your account. We'll send you a secure link to reset your password.", "Masukkan e-mel akaun anda. Kami akan hantar pautan untuk set semula kata laluan.") %>
        </p>

        <div class="field" style="margin-bottom: 0;">
          <label for="resetEmail"><%= Lang.t(request, "Account Email", "E-mel Akaun") %></label>
          <div class="control">
            <svg class="lead-i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="3"/><path d="m3.500 7.500 8.500 6 8.500-6"/></svg>
            <input type="email" id="resetEmail" name="resetEmail" required placeholder="<%= Lang.t(request, "e.g.", "cth.") %> user@keedflix.com">
          </div>
        </div>

        <div class="modal-actions">
          <button type="button" class="btn-cancel" onclick="closeForgotPasswordModal()"><%= Lang.t(request, "Cancel", "Batal") %></button>
          <button type="submit" class="btn-reset"><%= Lang.t(request, "Send Reset Link", "Hantar Pautan") %></button>
        </div>
      </form>
    </div>
  </div>

  <script>
  (function () {
    var $ = function (s) { return document.querySelector(s); };
    var form = $('#card'), emailEl = $('#email'), passEl = $('#password'), msg = $('#msg');
    var btn = $('#go'), goT = $('#go-t'), toggle = $('#toggle'), scene = $('#scene');
    var mi = $('#mi'), mt = $('#mt');

    var ICON_WARN = '<svg viewBox="0 0 24 24" fill="none" stroke="#23272F" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M10.300 3.900 1.800 18a2 2 0 0 0 1.700 3h17a2 2 0 0 0 1.700-3L13.700 3.900a2 2 0 0 0-3.400 0z"/><path d="M12 9v4M12 17h.01"/></svg>';
    var ICON_OK = '<svg viewBox="0 0 24 24" fill="none" stroke="#23272F" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="m8 12 3 3 5-6"/></svg>';

    // Reben bergerak: Reading, Writing, Counting
    var colors = ['#FF8FAB', '#2EC4B6', '#FFFDF8'];
    var words = ['<%= Lang.t(request, "Reading", "Membaca") %>', '<%= Lang.t(request, "Writing", "Menulis") %>', '<%= Lang.t(request, "Counting", "Mengira") %>'];
    var html = '';
    for (var half = 0; half < 2; half++) {
      for (var n = 0; n < 6; n++) {
        for (var w = 0; w < 3; w++) {
          html += '<span>' + words[w] + '</span><i style="--c:' + colors[(n + w) % 3] + '"></i>';
        }
      }
    }
    $('#track').innerHTML = html;

    // Kesan kedalaman pelekat
    document.addEventListener('pointermove', function (e) {
      scene.style.setProperty('--mx', ((e.clientX / window.innerWidth - 0.5) * 2).toFixed(3));
      scene.style.setProperty('--my', ((e.clientY / window.innerHeight - 0.5) * 2).toFixed(3));
    });

    toggle.addEventListener('click', function () {
      var show = passEl.type === 'password';
      passEl.type = show ? 'text' : 'password';
      toggle.textContent = show ? '<%= Lang.t(request, "Hide", "Sorok") %>' : '<%= Lang.t(request, "Show", "Tunjuk") %>';
      toggle.setAttribute('aria-pressed', String(show));
    });

    var roles = {
      Parent: {
        badge: '<%= Lang.t(request, "Parent Platform", "Platform Ibu Bapa") %>',
        cls: 'plat parent',
        lead: "<%= Lang.t(request, "Follow your child's progress, photo evidence and reports.", "Lihat perkembangan, bukti bergambar dan laporan anak anda.") %>"
      },
      Teacher: {
        badge: '<%= Lang.t(request, "Teacher Platform", "Platform Guru") %>',
        cls: 'plat teacher',
        lead: "<%= Lang.t(request, "Record Reading, Writing & Counting assessments and send monthly reports.", "Isi penilaian Membaca, Menulis & Mengira dan hantar laporan bulanan.") %>"
      },
      Admin: {
        badge: '<%= Lang.t(request, "Admin Platform", "Platform Pentadbir") %>',
        cls: 'plat admin',
        lead: "<%= Lang.t(request, "Manage students, teachers, classes and the whole Keedflix Centre system.", "Urus rekod murid, guru, kelas dan keseluruhan sistem Keedflix Centre.") %>"
      }
    };

    document.querySelectorAll('input[name="role"]').forEach(function (r) {
      r.addEventListener('change', function () {
        if (!r.checked) return;
        var c = roles[r.value] || roles.Parent;
        $('#plat').className = c.cls;
        $('#plat-t').textContent = c.badge;
        $('#lead').textContent = c.lead;
      });
    });

    function say(kind, text) {
      msg.className = 'msg ' + kind;
      mi.innerHTML = kind === 'ok' ? ICON_OK : ICON_WARN;
      mt.textContent = text;
      msg.hidden = false;
    }

    function fail(text, field) {
      say('err', text);
      form.classList.remove('shake');
      void form.offsetWidth;
      form.classList.add('shake');
      document.querySelectorAll('.field').forEach(function (f) { f.classList.remove('bad'); });
      if (field) { field.closest('.field').classList.add('bad'); field.focus(); }
    }

    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var em = emailEl.value.trim();
      if (!em) return fail('<%= Lang.t(request, "Please enter your email.", "Sila masukkan e-mel anda.") %>', emailEl);
      if (!passEl.value) return fail('<%= Lang.t(request, "Please enter your password.", "Sila masukkan kata laluan anda.") %>', passEl);

      document.querySelectorAll('.field').forEach(function (f) { f.classList.remove('bad'); });
      btn.disabled = true;
      goT.textContent = '<%= Lang.t(request, "Signing in...", "Sedang log masuk...") %>';
      form.submit();
    });

    window.openForgotPasswordModal = function () {
      $('#resetEmail').value = emailEl.value.trim();
      $('#forgotPasswordModal').style.display = 'flex';
    };

    window.closeForgotPasswordModal = function () {
      $('#forgotPasswordModal').style.display = 'none';
    };
  })();
  </script>

</body>
</html>