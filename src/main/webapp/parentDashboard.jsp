<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="bean.Parent"%>
<%@ page import="util.IconUtil"%>
<%@ page import="util.DatabaseConnection"%>
<%@ page import="java.sql.*"%>
<%@ page import="java.util.*"%>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Keedflix - Parent Platform</title>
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
                                        <h1 class="banner-title">Welcome back, <strong>${parentName}</strong></h1>
                                    </div>
                                    <p class="banner-subtitle">
                                        Logged in as: ${parentTitle} &bull; Connected to <strong>${currentStudent.name}</strong>
                                    </p>
                                </div>
                            </div>

                            <div class="banner-right">
                                <div class="banner-chevron" title="Tukar pilihan anak">
                                    <%= IconUtil.icon("ChevronDown", "icon-md") %>
                                </div>
                            </div>
                        </button>

                        <!-- Dropdown Menu List (Senarai Anak Berdaftar Under Parent) -->
                        <div class="banner-child-menu" id="bannerChildMenu">
                            <p style="font-size: 11px; font-weight: 900; color: #636E72; text-transform: uppercase; letter-spacing: 0.04em; margin: 0 0 12px 4px;">
                                SELECT REGISTERED CHILD (${not empty registeredChildren ? registeredChildren.size() : 1})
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
                                                                Current
                                                            </span>
                                                        </c:if>
                                                    </div>
                                                    <p style="font-size: 12px; color: #636E72; margin: 2px 0 0 0; font-weight: 600;">${child.className} &bull; Age: ${child.age}</p>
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
                                                    <span style="background: #FFD02C; color: #2D3436; border: 1.5px solid #2D3436; font-size: 10px; font-weight: 900; padding: 1px 8px; border-radius: 999px;">Current</span>
                                                </div>
                                                <p style="font-size: 12px; color: #636E72; margin: 2px 0 0 0; font-weight: 600;">${currentStudent.className} &bull; Age: ${currentStudent.age}</p>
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
                                <span class="metric-label">Developmental Score</span>
                                <div class="metric-icon-box bg-purple">
                                    <%= IconUtil.icon("Award", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${averageLevel}%</p>
                            <p class="metric-sub">Average mastery across 3 learning areas</p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label">Photo Evidence</span>
                                <div class="metric-icon-box bg-amber">
                                    <%= IconUtil.icon("Camera", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${photoProofsCount}</p>
                            <p class="metric-sub">Classroom photos verified by educators</p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label">Milestones Achieved</span>
                                <div class="metric-icon-box bg-emerald">
                                    <%= IconUtil.icon("CheckCircle", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${completedMilestones}</p>
                            <p class="metric-sub">Certificated early learning milestones</p>
                        </div>

                        <div class="metric-card">
                            <div class="metric-header">
                                <span class="metric-label">Academic Cycle</span>
                                <div class="metric-icon-box bg-rose">
                                    <%= IconUtil.icon("Calendar", "icon-sm") %>
                                </div>
                            </div>
                            <p class="metric-value">${academicCycle}</p>
                            <p class="metric-sub">Official term portfolio certified</p>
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
                                           ? pageContext.getAttribute("elStudentName").toString() : "Murid";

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
                        String targetDesc = (targetScale == 3) ? "Berkembang (Developing)"
                                          : (targetScale == 4) ? "Mahir (Proficient)"
                                          : "Cemerlang (Mastery)";

                        List<String> belowTargetDomains = new ArrayList<>();
                        if (pdReadScore < targetScale) {
                            belowTargetDomains.add("Membaca (Skala " + pdReadScore + "/" + targetScale + ")");
                        }
                        if (pdWriteScore < targetScale) {
                            belowTargetDomains.add("Menulis (Skala " + pdWriteScore + "/" + targetScale + ")");
                        }
                        if (pdCountScore < targetScale) {
                            belowTargetDomains.add("Mengira (Skala " + pdCountScore + "/" + targetScale + ")");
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
                                        <span>Makluman: <%= pdChildName %> (Umur <%= pdChildAge %> Tahun)</span>
                                    </h3>

                                    <% if (isBelowTarget) { %>
                                        <span class="pd-badge-danger">DI BAWAH SASARAN UMUR</span>
                                    <% } else { %>
                                        <span class="pd-badge-success">MENCAPAI SASARAN UMUR</span>
                                    <% } %>

                                    <span class="pd-badge-target">
                                        &#127919; Sasaran KSPK: Skala <%= targetScale %> (Skala <%= targetScale %>: <%= targetDesc %>)
                                    </span>
                                </div>

                                <% if (isBelowTarget) { %>
                                    <p class="pd-alert-desc">
                                        Bagi murid berumur <strong><%= pdChildAge %> tahun</strong>, pencapaian disasarkan pada <strong>Skala <%= targetScale %></strong>.
                                        Domain belum mencapai sasaran: <span class="pd-alert-domains"><%= belowDomainsText %></span>.
                                        Notifikasi amaran telah dipanjangkan ke portal ibu bapa untuk latihan rumah bersama guru.
                                    </p>
                                <% } else { %>
                                    <p class="pd-alert-desc">
                                        Tahniah! Bagi murid berumur <strong><%= pdChildAge %> tahun</strong>, pencapaian kesemua domain teras (Membaca, Menulis &amp; Mengira) telah memenuhi atau melepasi sasaran <strong>Skala <%= targetScale %></strong>.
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
                                    title="Radar Chart">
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
                                    title="Trend Chart">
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
                                        <span>Keedflix Centre News &amp; Weekly Bulletins</span>
                                    </h2>
                                    <p class="news-subtitle">Curriculum updates, reading &amp; counting activities, and upcoming centre events for families</p>
                                </div>
                            </div>
                            <a href="${pageContext.request.contextPath}/NewsServlet" class="btn-view-portal">
                                <span>View Full News Portal</span>
                                <%= IconUtil.icon("ArrowRight", "icon-sm") %>
                            </a>
                        </div>

                        <!-- Penapis Kategori -->
                        <div class="news-filters">
                            <span class="filter-label">
                                <%= IconUtil.icon("Filter", "icon-xs") %>
                                Category:
                            </span>
                            <button type="button" class="filter-btn active" onclick="filterNews('All', this)">All</button>
                            <button type="button" class="filter-btn" onclick="filterNews('Academic Focus', this)">Academic Focus</button>
                            <button type="button" class="filter-btn" onclick="filterNews('Announcement', this)">Announcement</button>
                            <button type="button" class="filter-btn" onclick="filterNews('Event', this)">Event</button>
                            <button type="button" class="filter-btn" onclick="filterNews('Holiday', this)">Holiday</button>
                            <button type="button" class="filter-btn" onclick="filterNews('Nutrition', this)">Nutrition</button>
                        </div>

                        <!-- Grid 3 Kad Berita Sebaris dari Oracle -->
                        <div class="news-grid" id="parentNewsGrid">
                            <c:choose>
                                <c:when test="${not empty parentNewsList}">
                                    <c:forEach var="news" items="${parentNewsList}" varStatus="loop">
                                        <c:set var="tagClass" value="tag-academic" />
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
                                            <c:when test="${news.category == 'Nutrition'}">
                                                <c:set var="tagClass" value="tag-nutrition" />
                                            </c:when>
                                        </c:choose>

                                        <div class="news-card ${news.pinned ? 'is-pinned' : ''}" 
                                             data-category="${news.category}"
                                             onclick="window.location.href='${pageContext.request.contextPath}/NewsServlet'"
                                             style="${loop.index >= 3 ? 'display: none;' : ''}">
                                            
                                            <div>
                                                <div class="nc-header">
                                                    <div style="display: flex; align-items: center; gap: 6px; flex-wrap: wrap;">
                                                        <span class="nc-tag ${tagClass}">${news.category}</span>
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
                                                            PINNED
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
                                        Tiada buletin terkini daripada pihak tadika buat masa ini.
                                    </div>
                                </c:otherwise>
                            </c:choose>

                            <div id="emptyFilterState" style="display: none; grid-column: 1 / -1; text-align: center; padding: 32px 20px; border: 2px dashed #CBD5E1; border-radius: 18px; color: #636E72; font-weight: 700;">
                                Tiada buletin dijumpai dalam kategori ini.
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