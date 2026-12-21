<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="bean.Parent"%>
<%@ page import="util.IconUtil"%>
<%@ page import="util.DatabaseConnection"%>
<%@ page import="java.sql.*"%>
<%@ page import="java.util.*"%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Keedflix - <%= Lang.t(request, "Parent Portal", "Portal Ibu Bapa") %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/parentDashboard.css">
</head>
<body>

    <div class="app-layout">
        
        <!-- 1. LEFT: SIDEBAR -->
        <aside class="app-sidebar-wrapper">
            <jsp:include page="sidebar.jsp" />
        </aside>

        <!-- 2. RIGHT: MAIN (HEADER + CONTENT) -->
        <main class="app-main-wrapper">
            
            <!-- A. HEADER SECTION -->
            <div class="app-header-wrapper">
                <jsp:include page="header.jsp" />
            </div>

            <!-- B. CONTENT BODY SECTION -->
            <div class="app-content-body">
                
                <div class="parent-platform-root" id="parent-platform-root">
                    
                    <!-- 1. Parent Title & Interactive Child Switcher Banner -->
                    <div class="banner-dropdown-wrapper" id="bannerDropdownWrapper">
                        <button type="button" class="banner-card" onclick="toggleBannerDropdown()">
                            <div class="banner-left">
                                <div class="heart-icon-box">
                                    <%= IconUtil.icon("Heart", "icon-lg") %>
                                </div>
                                <div>
                                    <div class="banner-title-group">
                                        <h1 class="banner-title"><%= Lang.t(request, "Welcome back,", "Selamat kembali,") %> <strong>${parentName}</strong></h1>
                                    </div>
                                    <p class="banner-subtitle">
                                        <%= Lang.t(request, "Logged in as: Guardian", "Log masuk sebagai: Penjaga") %> &bull; <%= Lang.t(request, "Linked to", "Dipautkan dengan") %> <strong>${currentStudent.name}</strong>
                                    </p>
                                </div>
                            </div>

                            <div class="banner-right">
                                <div class="banner-chevron" title="<%= Lang.t(request, "Change child", "Tukar pilihan anak") %>">
                                    <%= IconUtil.icon("ChevronDown", "icon-md") %>
                                </div>
                            </div>
                        </button>

                        <!-- Dropdown Menu List (Senarai Anak Berdaftar Under Parent) -->
                        <div class="banner-child-menu" id="bannerChildMenu">
                            <p style="font-size: 11px; font-weight: 900; color: #636E72; text-transform: uppercase; letter-spacing: 0.04em; margin: 0 0 12px 4px;">
                                <%= Lang.t(request, "CHOOSE YOUR CHILD", "PILIH ANAK BERDAFTAR") %> (${not empty registeredChildren ? registeredChildren.size() : 1})
                            </p>
                            
                            <c:choose>
                                <c:when test="${not empty registeredChildren}">
                                    <c:forEach var="child" items="${registeredChildren}">
                                        <a href="${pageContext.request.contextPath}/parentDashboard?studentId=${child.id}" class="child-option ${child.id == currentStudent.id ? 'selected' : ''}">
                                            <div style="display: flex; align-items: center; gap: 12px;">
                                                <span style="background: ${child.id == currentStudent.id ? '#FFB3C6' : '#FAF5EF'}; border: 2px solid #2D3436; border-radius: 50%; width: 42px; height: 42px; display: flex; justify-content: center; align-items: center; flex-shrink: 0;">
                                                    <%= IconUtil.icon("Smile", "icon-sm") %>
                                                </span>
                                                <div>
                                                    <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap;">
                                                        <p style="font-size: 15px; font-weight: 900; margin: 0; color: #2D3436;">${child.name}</p>
                                                        <c:if test="${child.id == currentStudent.id}">
                                                            <span style="background: #FFD02C; color: #2D3436; border: 1.5px solid #2D3436; font-size: 10px; font-weight: 900; padding: 1px 8px; border-radius: 999px;">
                                                                <%= Lang.t(request, "Current", "Semasa") %>
                                                            </span>
                                                        </c:if>
                                                    </div>
                                                    <p style="font-size: 12px; color: #636E72; margin: 2px 0 0 0; font-weight: 600;">${child.className} &bull; <%= Lang.t(request, "Age:", "Umur:") %> ${child.age} <%= Lang.t(request, "Years", "Tahun") %></p>
                                                </div>
                                            </div>
                                            <c:if test="${child.id == currentStudent.id}">
                                                <div style="background: #2D3436; color: white; width: 26px; height: 26px; border-radius: 50%; display: flex; align-items: center; justify-content: center; flex-shrink: 0;">
                                                    <%= IconUtil.icon("Check", "icon-xs") %>
                                                </div>
                                            </c:if>
                                        </a>
                                    </c:forEach>
                                </c:when>
                                <c:otherwise>
                                    <div class="child-option selected" style="cursor: default;">
                                        <div style="display: flex; align-items: center; gap: 12px;">
                                            <span style="background: #FFB3C6; border: 2px solid #2D3436; border-radius: 50%; width: 42px; height: 42px; display: flex; justify-content: center; align-items: center;">
                                                <%= IconUtil.icon("Smile", "icon-sm") %>
                                            </span>
                                            <div>
                                                <div style="display: flex; align-items: center; gap: 8px;">
                                                    <p style="font-size: 15px; font-weight: 900; margin: 0; color: #2D3436;">${currentStudent.name}</p>
                                                    <span style="background: #FFD02C; color: #2D3436; border: 1.5px solid #2D3436; font-size: 10px; font-weight: 900; padding: 1px 8px; border-radius: 999px;"><%= Lang.t(request, "Current", "Semasa") %></span>
                                                </div>
                                                <p style="font-size: 12px; color: #636E72; margin: 2px 0 0 0; font-weight: 600;">${currentStudent.className} &bull; <%= Lang.t(request, "Age:", "Umur:") %> ${currentStudent.age} <%= Lang.t(request, "Years", "Tahun") %></p>
                                            </div>
                                        </div>
                                        <div style="background: #2D3436; color: white; width: 26px; height: 26px; border-radius: 50%; display: flex; align-items: center; justify-content: center;">
                                            <%= IconUtil.icon("Check", "icon-xs") %>
                                        </div>
                                    </div>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </div>

                    <!-- 2. Quick Metrics Cards -->
                    <div class="metrics-grid">
                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Progress Score", "Skor Perkembangan") %></span>
                                <div class="metric-icon-box bg-purple">
                                    <%= IconUtil.icon("Award", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${averageLevel}%</p>
                            <p class="metric-sub"><%= Lang.t(request, "Average mastery across the 3 learning areas", "Purata penguasaan merentas 3 domain pembelajaran") %></p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Photo Evidence", "Bukti Bergambar") %></span>
                                <div class="metric-icon-box bg-amber">
                                    <%= IconUtil.icon("Camera", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${photoProofsCount}</p>
                            <p class="metric-sub"><%= Lang.t(request, "Class activity photos verified by the teacher", "Foto aktiviti kelas yang disahkan oleh pendidik") %></p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Milestones Achieved", "Pencapaian Dicapai") %></span>
                                <div class="metric-icon-box bg-emerald">
                                    <%= IconUtil.icon("CheckCircle", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${completedMilestones}</p>
                            <p class="metric-sub"><%= Lang.t(request, "Early development milestones confirmed", "Tahap perkembangan awal yang telah diperakui") %></p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label"><%= Lang.t(request, "Academic Session", "Sesi Akademik") %></span>
                                <div class="metric-icon-box bg-rose">
                                    <%= IconUtil.icon("Calendar", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${academicCycle}</p>
                            <p class="metric-sub"><%= Lang.t(request, "Official verified term portfolio", "Portfolio rasmi penggal yang disahkan") %></p>
                        </div>
                    </div>

                    <!-- 2B. Educator KSPK Target Alert Banner -->
                    <c:set var="elStudentId" value="${currentStudent.id}" />
                    <c:set var="elStudentName" value="${currentStudent.name}" />
                    <c:set var="elStudentAge" value="${currentStudent.age}" />
                    <%
                        int pdStuId = 0;
                        try {
                            Object idObj = pageContext.getAttribute("elStudentId");
                            if (idObj != null && !idObj.toString().trim().isEmpty()) {
                                pdStuId = Integer.parseInt(idObj.toString().trim());
                            }
                        } catch (Exception ignored) {}

                        String pdChildName = (pageContext.getAttribute("elStudentName") != null && !pageContext.getAttribute("elStudentName").toString().isEmpty())
                                           ? pageContext.getAttribute("elStudentName").toString() : Lang.t(request, "Student", "Murid");

                        int pdChildAge = 5;
                        try {
                            Object ageObj = pageContext.getAttribute("elStudentAge");
                            if (ageObj != null && !ageObj.toString().trim().isEmpty()) {
                                pdChildAge = Integer.parseInt(ageObj.toString().trim().replaceAll("[^0-9]", ""));
                            }
                        } catch (Exception ignored) {}

                        int pdReadScore = 4;
                        int pdWriteScore = 4;
                        int pdCountScore = 4;

                        if (pdStuId > 0) {
                            try (Connection conn = DatabaseConnection.getConnection()) {
                                if (conn != null) {
                                    String sqlLatest = "SELECT readingRating, writingRating, countingRating " +
                                                       "FROM LEARNINGPROGRESS " +
                                                       "WHERE studentID = ? " +
                                                       "ORDER BY progressDate DESC, progressID DESC";
                                    try (PreparedStatement ps = conn.prepareStatement(sqlLatest)) {
                                        ps.setInt(1, pdStuId);
                                        try (ResultSet rs = ps.executeQuery()) {
                                            if (rs.next()) {
                                                int rVal = rs.getInt("readingRating");
                                                int wVal = rs.getInt("writingRating");
                                                int cVal = rs.getInt("countingRating");
                                                if (rVal > 0) pdReadScore = rVal;
                                                if (wVal > 0) pdWriteScore = wVal;
                                                if (cVal > 0) pdCountScore = cVal;
                                            }
                                        }
                                    }
                                }
                            } catch (Exception e) {
                                e.printStackTrace();
                            }
                        }

                        // Sasaran KSPK mengikut umur (4 thn = Skala 3, 5 thn = Skala 4, 6 thn = Skala 5)
                        int targetScale = (pdChildAge <= 4) ? 3 : (pdChildAge == 5) ? 4 : 5;
                        String targetDesc = (targetScale == 3) ? Lang.t(request, "Developing", "Berkembang")
                                          : (targetScale == 4) ? Lang.t(request, "Proficient", "Mahir")
                                          : Lang.t(request, "Mastered", "Cemerlang");

                        String skala = Lang.t(request, "Scale", "Skala");
                        List<String> belowTargetDomains = new ArrayList<>();
                        if (pdReadScore < targetScale) {
                            belowTargetDomains.add(Lang.t(request, "Reading", "Membaca") + " (" + skala + " " + pdReadScore + "/" + targetScale + ")");
                        }
                        if (pdWriteScore < targetScale) {
                            belowTargetDomains.add(Lang.t(request, "Writing", "Menulis") + " (" + skala + " " + pdWriteScore + "/" + targetScale + ")");
                        }
                        if (pdCountScore < targetScale) {
                            belowTargetDomains.add(Lang.t(request, "Counting", "Mengira") + " (" + skala + " " + pdCountScore + "/" + targetScale + ")");
                        }

                        boolean isBelowTarget = !belowTargetDomains.isEmpty();
                        String belowDomainsText = String.join(", ", belowTargetDomains);
                    %>

                    <div class="pd-alert-banner <%= isBelowTarget ? "" : "is-achieved" %>">
                        <div class="pd-alert-left">
                            <div class="pd-alert-icon-box">
                                <%= IconUtil.icon(isBelowTarget ? "AlertTriangle" : "CheckCircle", "icon-md") %>
                            </div>

                            <div class="pd-alert-body">
                                <div class="pd-alert-header-row">
                                    <h3 class="pd-alert-title">
                                        <span><%= isBelowTarget ? "&#9888;&#65039;" : "&#9989;" %></span>
                                        <span><%= Lang.t(request, "Notice:", "Makluman:") %> <%= pdChildName %> (<%= Lang.t(request, "Age", "Umur") %> <%= pdChildAge %><%= Lang.t(request, "", " Tahun") %>)</span>
                                    </h3>

                                    <% if (isBelowTarget) { %>
                                        <span class="pd-badge-danger"><%= Lang.t(request, "BELOW AGE TARGET", "DI BAWAH SASARAN UMUR") %></span>
                                    <% } else { %>
                                        <span class="pd-badge-success"><%= Lang.t(request, "AGE TARGET MET", "MENCAPAI SASARAN UMUR") %></span>
                                    <% } %>
                                </div>

                                <% if (isBelowTarget) { %>
                                    <p class="pd-alert-desc">
                                        <%= Lang.t(request, "For children aged", "Bagi murid berumur") %> <strong><%= pdChildAge %> <%= Lang.t(request, "years", "tahun") %></strong>, <%= Lang.t(request, "the target is", "pencapaian disasarkan pada") %> <strong><%= skala %> <%= targetScale %></strong>.
                                        <%= Lang.t(request, "Areas below target:", "Domain belum mencapai sasaran:") %> <span class="pd-alert-domains"><%= belowDomainsText %></span>.
                                        <%= Lang.t(request, "An alert has been sent to the parent portal so you can practise at home with guidance from the teacher.", "Notifikasi amaran telah dipanjangkan ke portal ibu bapa untuk latihan rumah bersama guru.") %>
                                    </p>
                                <% } else { %>
                                    <p class="pd-alert-desc">
                                        <%= Lang.t(request, "Well done! For children aged", "Tahniah! Bagi murid berumur") %> <strong><%= pdChildAge %> <%= Lang.t(request, "years", "tahun") %></strong>, <%= Lang.t(request, "all core areas (Reading, Writing &amp; Counting) have met or passed the target of", "pencapaian kesemua domain teras (Membaca, Menulis &amp; Mengira) telah memenuhi atau melepasi sasaran") %> <strong><%= skala %> <%= targetScale %></strong>.
                                    </p>
                                <% } %>
                            </div>
                        </div>
                    </div>

                    <!-- 3. Child Developmental Balance Charts Row -->
                    <div class="charts-row">
                        <!-- Kotak Radar Chart -->
                        <div style="width: 100%; height: 560px;">
                            <iframe src="${pageContext.request.contextPath}/RadarChartServlet?studentId=${currentStudent.id}" 
                                    width="100%" 
                                    height="100%" 
                                    frameborder="0" 
                                    scrolling="no"
                                    allowtransparency="true"
                                    style="background: transparent; display: block;"
                                    title="<%= Lang.t(request, "Radar chart", "Carta Radar") %>">
                            </iframe>
                        </div>
                        
                        <!-- Kotak Trend Chart -->
                        <div style="width: 100%; height: 560px;">
                            <iframe src="${pageContext.request.contextPath}/TrendChartServlet?studentId=${currentStudent.id}" 
                                    width="100%" 
                                    height="100%" 
                                    frameborder="0" 
                                    scrolling="no"
                                    allowtransparency="true"
                                    style="background: transparent; display: block;"
                                    title="<%= Lang.t(request, "Trend chart", "Carta Trend") %>">
                            </iframe>
                        </div>
                    </div>
                    
                    <!-- 4. Keedflix Centre News & Weekly Bulletins (Oracle DB - 3 Column Grid) -->
                    <div class="news-section">
                        
                        <!-- Header Berita -->
                        <div class="news-header-container">
                            <div class="news-header-left">
                                <div class="news-icon-box">
                                    <%= IconUtil.icon("Newspaper", "icon-md") %>
                                </div>
                                <div>
                                    <h2 class="news-title">
                                        <span class="news-title-dot"></span>
                                        <span><%= Lang.t(request, "News &amp; Weekly Bulletins", "Berita &amp; Buletin Mingguan") %></span>
                                    </h2>
                                    <p class="news-subtitle"><%= Lang.t(request, "Curriculum updates, reading &amp; counting activities, and upcoming kindergarten events for families", "Kemas kini kurikulum, aktiviti membaca &amp; mengira, serta acara tadika akan datang untuk keluarga") %></p>
                                </div>
                            </div>
                            <a href="${pageContext.request.contextPath}/NewsServlet" class="btn-view-portal">
                                <span><%= Lang.t(request, "View All News", "Lihat Portal Berita Penuh") %></span>
                                <%= IconUtil.icon("ArrowRight", "icon-sm") %>
                            </a>
                        </div>

                        <!-- Penapis Kategori -->
                        <div class="news-filters">
                            <span class="filter-label">
                                <%= IconUtil.icon("Filter", "icon-xs") %>
                                <%= Lang.t(request, "Category:", "Kategori:") %>
                            </span>
                            <button type="button" class="filter-btn active" onclick="filterNews('All', this)"><%= Lang.t(request, "All", "Semua") %></button>
                            <button type="button" class="filter-btn" onclick="filterNews('Academic Focus', this)"><%= Lang.t(request, "Academic Focus", "Fokus Akademik") %></button>
                            <button type="button" class="filter-btn" onclick="filterNews('Announcement', this)"><%= Lang.t(request, "Announcement", "Pengumuman") %></button>
                            <button type="button" class="filter-btn" onclick="filterNews('Event', this)"><%= Lang.t(request, "Event", "Acara") %></button>
                            <button type="button" class="filter-btn" onclick="filterNews('Holiday', this)"><%= Lang.t(request, "Holiday", "Cuti") %></button>
                        </div>

                        <!-- Grid 3 Kad Berita Sebaris dari Oracle -->
                        <div class="news-grid" id="parentNewsGrid">
                            <c:choose>
                                <c:when test="${not empty parentNewsList}">
                                    <c:forEach var="news" items="${parentNewsList}" varStatus="loop">
                                        <c:set var="tagClass" value="tag-academic" />
                                        <c:set var="newsCategory" value="${news.category}" />
                                        <%
                                            // Hanya label paparan diterjemah. Nilai dalam Oracle tidak berubah.
                                            String newsCategory = String.valueOf(pageContext.getAttribute("newsCategory"));
                                            String categoryLabel = "Academic Focus".equals(newsCategory) ? Lang.t(request, "Academic Focus", "Fokus Akademik")
                                                                 : "Announcement".equals(newsCategory) ? Lang.t(request, "Announcement", "Pengumuman")
                                                                 : "Event".equals(newsCategory) ? Lang.t(request, "Event", "Acara")
                                                                 : "Holiday".equals(newsCategory) ? Lang.t(request, "Holiday", "Cuti")
                                                                 : "Alert".equals(newsCategory) ? Lang.t(request, "Alert", "Amaran")
                                                                 : newsCategory;
                                        %>
                                        <c:choose>
                                            <c:when test="${news.category == 'Alert'}">
                                                <c:set var="tagClass" value="tag-alert" />
                                            </c:when>
                                            <c:when test="${news.category == 'Announcement'}">
                                                <c:set var="tagClass" value="tag-announcement" />
                                            </c:when>
                                            <c:when test="${news.category == 'Event'}">
                                                <c:set var="tagClass" value="tag-event" />
                                            </c:when>
                                            <c:when test="${news.category == 'Holiday'}">
                                                <c:set var="tagClass" value="tag-holiday" />
                                            </c:when>
                                        </c:choose>

                                        <div class="news-card ${news.pinned ? 'is-pinned' : ''}" 
                                             data-category="${news.category}"
                                             onclick="window.location.href='${pageContext.request.contextPath}/NewsServlet'"
                                             style="${loop.index >= 3 ? 'display: none;' : ''}">
                                            
                                            <div>
                                                <div class="nc-header">
                                                    <div style="display: flex; align-items: center; gap: 6px; flex-wrap: wrap;">
                                                        <span class="nc-tag ${tagClass}"><%= categoryLabel %></span>
                                                        <c:if test="${news.attCount > 0}">
                                                            <span class="nc-att-badge">
                                                                <%= IconUtil.icon("Paperclip", "icon-xs") %>
                                                                ${news.attCount}
                                                            </span>
                                                        </c:if>
                                                    </div>

                                                    <c:if test="${news.pinned}">
                                                        <span class="nc-pinned">
                                                            <%= IconUtil.icon("Pin", "icon-xs") %>
                                                            <%= Lang.t(request, "PINNED", "DISEMATKAN") %>
                                                        </span>
                                                    </c:if>
                                                </div>

                                                <h3 class="nc-title">${news.title}</h3>
                                                <p class="nc-excerpt">${news.content}</p>
                                            </div>

                                            <div class="nc-footer">
                                                <span class="nc-author" title="${news.author}">
                                                    <%= IconUtil.icon("User", "icon-xs") %>
                                                    <span class="nc-author-text">${news.author}</span>
                                                </span>
                                                <span class="nc-date">
                                                    <%= IconUtil.icon("Calendar", "icon-xs") %>
                                                    <span>${news.date}</span>
                                                </span>
                                            </div>
                                        </div>
                                    </c:forEach>
                                </c:when>
                                <c:otherwise>
                                    <div style="grid-column: 1 / -1; text-align: center; padding: 36px 20px; border: 2px dashed #CBD5E1; border-radius: 18px; color: #636E72; font-weight: 700;">
                                        <%= Lang.t(request, "There are no bulletins from the kindergarten right now.", "Tiada buletin terkini daripada pihak tadika buat masa ini.") %>
                                    </div>
                                </c:otherwise>
                            </c:choose>

                            <div id="emptyFilterState" style="display: none; grid-column: 1 / -1; text-align: center; padding: 32px 20px; border: 2px dashed #CBD5E1; border-radius: 18px; color: #636E72; font-weight: 700;">
                                <%= Lang.t(request, "No bulletins found in this category.", "Tiada buletin dijumpai dalam kategori ini.") %>
                            </div>
                        </div>
                    </div>

                </div>

            </div>
            
        </main>
    </div>

    <!-- SCRIPT FOR INTERACTIVITY -->
    <script>
        function toggleBannerDropdown() {
            const wrapper = document.getElementById('bannerDropdownWrapper');
            const menu = document.getElementById('bannerChildMenu');
            if (wrapper && menu) {
                wrapper.classList.toggle('open');
                menu.classList.toggle('show');
            }
        }

        function filterNews(category, btn) {
            document.querySelectorAll('.news-filters .filter-btn').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');

            const cards = document.querySelectorAll('#parentNewsGrid .news-card');
            let shown = 0;

            cards.forEach(card => {
                const matches = (category === 'All' || card.dataset.category.toLowerCase() === category.toLowerCase());
                if (matches && shown < 3) {
                    card.style.display = 'flex';
                    shown++;
                } else {
                    card.style.display = 'none';
                }
            });

            const emptyState = document.getElementById('emptyFilterState');
            if (emptyState) {
                emptyState.style.display = (cards.length > 0 && shown === 0) ? 'block' : 'none';
            }
        }

        window.onclick = function(event) {
            if (!event.target.closest('#bannerDropdownWrapper')) {
                const wrapper = document.getElementById('bannerDropdownWrapper');
                const menu = document.getElementById('bannerChildMenu');
                if (wrapper) wrapper.classList.remove('open');
                if (menu) menu.classList.remove('show');
            }
        };
    </script>

    <jsp:include page="icons.jsp" />
</body>
</html>