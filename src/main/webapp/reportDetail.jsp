<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="bean.Student"%>
<%@ page import="bean.LearningProgress"%>
<%@ page import="util.IconUtil"%>
<%@ page import="java.util.List"%>
<%@ page import="java.util.ArrayList"%>

<%!
    public static class DomainCardView {
        public int progressId;
        public String domain, hdrClass, barClass, iconName;
        public String topic, status, notes;
        public int scaleVal, pctDisplay;

        DomainCardView(int progressId, String domain, String hdrClass, String barClass, String iconName,
                       String topic, int scaleVal, String status, String notes) {
            this.progressId = progressId;
            this.domain = domain;
            this.hdrClass = hdrClass;
            this.barClass = barClass;
            this.iconName = iconName;
            this.topic = (topic != null && !topic.trim().isEmpty()) ? topic.trim() : domain;
            this.scaleVal = Math.max(1, Math.min(5, scaleVal));
            this.pctDisplay = this.scaleVal * 20;
            this.status = (status != null && !status.trim().isEmpty()) ? status.trim() : "Proficient";
            this.notes = (notes != null && !notes.trim().isEmpty()) ? notes.trim() : "";
        }
    }
%>

<%
    Student student = (Student) request.getAttribute("student");
    String studentClassName = (String) request.getAttribute("studentClassName");
    if (studentClassName == null || studentClassName.trim().isEmpty()) {
        studentClassName = "Kindergarten 3B";
    }

    String reportDate = (String) request.getAttribute("reportDate");
    List<LearningProgress> records = (List<LearningProgress>) request.getAttribute("records");
    Integer avgObj = (Integer) request.getAttribute("avgPercentage");
    int avgPercentage = (avgObj != null) ? avgObj : 0;
    boolean isLatest = Boolean.TRUE.equals(request.getAttribute("isLatest"));
    boolean isParent = Boolean.TRUE.equals(request.getAttribute("isParent"));
    boolean isAdmin  = Boolean.TRUE.equals(request.getAttribute("isAdmin"));

    if (student == null) {
        response.sendRedirect(request.getContextPath() + "/learningProgress");
        return;
    }

    int studentAge = (student.getStudentAge() != null && student.getStudentAge() > 0) ? student.getStudentAge() : 5;
    int targetScale = (studentAge >= 6) ? 5 : (studentAge == 5 ? 4 : 3);

    List<DomainCardView> domainCards = new ArrayList<>();
    boolean hasAlert = false;
    String sharedHomeRec = "";

    if (records != null && !records.isEmpty()) {
        LearningProgress primary = records.get(0);

        DomainCardView countingCard = new DomainCardView(
            primary.getProgressID(), Lang.t(request, "Counting", "Mengira"), "hdr-counting", "bar-counting", "Hash",
            primary.getCountingTopic(), primary.getCountingRating(), primary.getCountingStatus(), primary.getCountingComment()
        );
        DomainCardView writingCard = new DomainCardView(
            primary.getProgressID(), Lang.t(request, "Writing", "Menulis"), "hdr-writing", "bar-writing", "PenTool",
            primary.getWritingTopic(), primary.getWritingRating(), primary.getWritingStatus(), primary.getWritingComment()
        );
        DomainCardView readingCard = new DomainCardView(
            primary.getProgressID(), Lang.t(request, "Reading", "Membaca"), "hdr-reading", "bar-reading", "BookOpen",
            primary.getReadingTopic(), primary.getReadingRating(), primary.getReadingStatus(), primary.getReadingComment()
        );

        domainCards.add(countingCard);
        domainCards.add(writingCard);
        domainCards.add(readingCard);

        if (countingCard.scaleVal < targetScale || writingCard.scaleVal < targetScale || readingCard.scaleVal < targetScale) {
            hasAlert = true;
        }

        if (primary.getHomeRecommendation() != null && !primary.getHomeRecommendation().trim().isEmpty()) {
            sharedHomeRec = primary.getHomeRecommendation().trim();
        }
    }

    if (sharedHomeRec.isEmpty()) {
        sharedHomeRec = Lang.t(request, "Try to spend 10–15 minutes a day reading a picture book with your child, practising pencil grip through free drawing, and counting everyday objects at home.", "Ibu bapa digalakkan meluangkan masa 10–15 minit setiap hari untuk membaca buku cerita bergambar bersama anak, melatih genggaman pensel melalui aktiviti melukis bebas, dan mengira objek harian di rumah secara santai.");
    }

    // Format tarikh ikut bahasa pilihan (menyokong yyyy-MM-dd dan dd-MM-yyyy)
    String formattedDate = (reportDate != null) ? reportDate : Lang.t(request, "No Date", "Tanpa Tarikh");
    if (reportDate != null && reportDate.contains("-")) {
        String[] parts = reportDate.split("-");
        if (parts.length == 3) {
            String[] months = Lang.months(request);
            try {
                int y, m, d;
                if (parts[0].length() == 4) {
                    y = Integer.parseInt(parts[0]);
                    m = Integer.parseInt(parts[1]);
                    d = Integer.parseInt(parts[2]);
                } else {
                    d = Integer.parseInt(parts[0]);
                    m = Integer.parseInt(parts[1]);
                    y = Integer.parseInt(parts[2]);
                }
                if (m >= 1 && m <= 12) {
                    formattedDate = d + " " + months[m - 1] + " " + y;
                }
            } catch (Exception ignored) {}
        }
    }

    String assessorDisplay = (String) request.getAttribute("assessorName");
    if (assessorDisplay == null || assessorDisplay.trim().isEmpty()) {
        assessorDisplay = (session.getAttribute("userName") != null && !isParent)
                ? session.getAttribute("userName").toString()
                : "Ms. Clara Davis";
    }
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Full Assessment Report", "Laporan Penuh Pentaksiran") %> - <%= student.getStudentName() %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/reportDetail.css">
</head>
<body>

<div class="app-layout">
    <aside class="app-sidebar-wrapper">
        <% request.setAttribute("activeTab", "progress"); %>
        <jsp:include page="sidebar.jsp" />
    </aside>

    <main class="app-main-wrapper">
        <div class="app-header-wrapper">
            <jsp:include page="header.jsp" />
        </div>

        <div class="app-content-body">
            <div class="rd-container">

                <!-- TOP ACTION BAR -->
                <div class="rd-topbar no-print">
                    <div style="display: flex; align-items: center; gap: 14px; flex-wrap: wrap;">
                        <a href="${pageContext.request.contextPath}/ProgressServlet?studentId=<%= student.getStudentID() %>" class="nb-btn">
                            <%= IconUtil.icon("ArrowLeft", "icon-xs") %>
                            <span><%= Lang.t(request, "Back to Report List", "Kembali ke Senarai Laporan") %></span>
                        </a>
                    </div>

                    <div style="display: flex; align-items: center; gap: 10px;">
                        <% if (isAdmin) { %>
                            <button type="button" onclick="window.print()" class="nb-btn">
                                <%= IconUtil.icon("Printer", "icon-xs") %>
                                <span><%= Lang.t(request, "Print / PDF", "Cetak / PDF") %></span>
                            </button>
                        <% } %>
                    </div>
                </div>

                <!-- MAIN BANNER: STUDENT & REPORT METADATA -->
                <div class="nb-card">
                    <div class="rd-banner-top">
                        <div>
                            <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap; margin-bottom: 10px;">
                                <% if (isLatest) { %>
                                    <span class="nb-pill-badge badge-emerald">
                                        <%= IconUtil.icon("Star", "icon-xs") %> <%= Lang.t(request, "Current Record", "Rekod Semasa") %>
                                    </span>
                                <% } else { %>
                                    <span class="nb-pill-badge badge-amber">
                                        <%= IconUtil.icon("Clock", "icon-xs") %> <%= Lang.t(request, "Previous Record", "Rekod Terdahulu") %>
                                    </span>
                                <% } %>
                                <span class="badge-date">
                                    <%= IconUtil.icon("Calendar", "icon-xs") %>
                                    <span><%= reportDate != null ? reportDate : "-" %> · <%= formattedDate %></span>
                                </span>
                            </div>

                            <h2 style="font-size: 1.75rem; font-weight: 900; letter-spacing: -0.5px; margin-bottom: 8px;">
                                <%= Lang.t(request, "Full Assessment Report: 3 KSPK Core Areas", "Laporan Penuh Pentaksiran Bersepadu 3 Teras KSPK") %>
                            </h2>

                            <div style="display: flex; align-items: center; gap: 10px; flex-wrap: wrap; font-size: 0.85rem; font-weight: 700; color: #475569;">
                                <span style="color: #2D3436;"><strong><%= Lang.t(request, "Student:", "Murid:") %></strong> <%= student.getStudentName() %></span>
                                <span>·</span>
                                <span><strong><%= Lang.t(request, "Age:", "Umur:") %></strong> <%= studentAge %> <%= Lang.t(request, "Years", "Tahun") %></span>
                                <span>·</span>
                                <span><strong><%= Lang.t(request, "Class:", "Kelas:") %></strong> <%= studentClassName %></span>
                                <span>·</span>
                                <span><strong><%= Lang.t(request, "Assessor:", "Penilai:") %></strong> <%= assessorDisplay %></span>
                            </div>
                        </div>

                        <!-- PURATA KESELURUHAN -->
                        <div class="rd-avg-box">
                            <span style="font-size: 10px; font-weight: 900; text-transform: uppercase; letter-spacing: 0.04em; display: block;">
                                <%= Lang.t(request, "Overall Average", "Purata Keseluruhan") %>
                            </span>
                            <span style="font-size: 2.1rem; font-weight: 900; display: block; margin: 2px 0;">
                                <%= avgPercentage %>%
                            </span>
                            <span style="font-size: 11px; font-weight: 800; display: block;">
                                <%= avgPercentage >= 85 ? Lang.t(request, "Excellent", "Tahap Cemerlang") : (avgPercentage >= 70 ? Lang.t(request, "Good Mastery", "Tahap Penguasaan Baik") : Lang.t(request, "Needs Guidance", "Tahap Bimbingan")) %>
                            </span>
                        </div>
                    </div>

                    <!-- AGE BENCHMARK ALERT BANNER -->
                    <% if (studentAge >= 6 && hasAlert) { %>
                        <div class="rd-alert-box rd-alert-warn">
                            <span style="flex-shrink: 0; margin-top: 2px;"><%= IconUtil.icon("AlertTriangle", "icon-sm") %></span>
                            <div>
                                <strong style="font-weight: 900; display: block;">
                                    <%= Lang.t(request, "KSPK Development Target (Age 6 - Target: Scale 5/5):", "Status Sasaran Perkembangan KSPK (Umur 6 Tahun - Sasaran: Skala 5/5):") %>
                                </strong>
                                <span>
                                    <%= Lang.t(request, "For children aged 6, the KSPK target is Scale 5/5 to prepare for Year 1. Some areas in this report still need more practice.", "Bagi murid berumur 6 tahun, sasaran kompetensi penuh KSPK adalah Skala 5/5 bagi persediaan ke Tahun 1. Terdapat domain dalam laporan ini yang masih memerlukan pengukuhan.") %>
                                </span>
                            </div>
                        </div>
                    <% } %>
                </div>

                <!-- 3 DEDICATED NEOBRUTALISM CONTAINERS FOR THE 3 CORE DOMAINS -->
                <div>
                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 16px;">
                        <h3 style="font-size: 1.25rem; font-weight: 900; display: flex; align-items: center; gap: 8px;">
                            <%= IconUtil.icon("Sparkles", "icon-sm") %>
                            <span><%= Lang.t(request, "Details of the 3 Core Learning Areas (KSPK)", "Perincian 3 Domain Teras Pembelajaran (KSPK)") %></span>
                        </h3>
                        <span style="font-size: 12px; font-weight: 800; color: #475569; background: #FFFFFF; border: 2px solid #2D3436; padding: 4px 14px; border-radius: 999px;">
                            <%= domainCards.size() %> <%= Lang.t(request, "Areas Assessed", "Teras Dinilai") %>
                        </span>
                    </div>

                    <% if (domainCards.isEmpty()) { %>
                        <div class="nb-card" style="text-align: center; color: #64748B; font-weight: 700;">
                            <%= Lang.t(request, "No assessment record found for this date.", "Tiada rekod pentaksiran ditemui bagi tarikh ini.") %>
                        </div>
                    <% } else { %>
                        <div class="rd-domain-grid">
                            <% for (DomainCardView card : domainCards) {
                                boolean isBelowTarget = (card.scaleVal < targetScale);
                                String scaleLabel =
                                    (card.scaleVal == 5) ? Lang.t(request, "Level 5 - Fully mastered", "Tahap 5 - Mahir Sepenuhnya") :
                                    (card.scaleVal == 4) ? Lang.t(request, "Level 4 - Capable &amp; consistent", "Tahap 4 - Cekap &amp; Konsisten") :
                                    (card.scaleVal == 3) ? Lang.t(request, "Level 3 - Developing", "Tahap 3 - Sedang Berkembang") :
                                    (card.scaleVal == 2) ? Lang.t(request, "Level 2 - Learning the basics", "Tahap 2 - Pengenalan Asas") :
                                                           Lang.t(request, "Level 1 - Needs guidance", "Tahap 1 - Memerlukan Bimbingan");
                            %>
                                <div class="rd-domain-card">
                                    <!-- Card Header -->
                                    <div class="rd-domain-header <%= card.hdrClass %>">
                                        <div style="display: flex; align-items: center; gap: 10px;">
                                            <div class="rd-icon-box">
                                                <%= IconUtil.icon(card.iconName, "icon-sm") %>
                                            </div>
                                            <div>
                                                <h4 style="font-size: 1.05rem; font-weight: 900;"><%= card.domain %></h4>
                                                <span style="font-size: 11px; font-weight: 700; opacity: 0.92;">
                                                    <%= Lang.t(request, "KSPK Core", "Teras KSPK") %> · ID: <%= card.progressId %>
                                                </span>
                                            </div>
                                        </div>
                                        <div style="text-align: right;">
                                            <span style="font-size: 1.2rem; font-weight: 900; display: block;"><%= card.pctDisplay %>%</span>
                                            <span style="font-size: 10px; font-weight: 800; text-transform: uppercase;"><%= Lang.status(request, card.status) %></span>
                                        </div>
                                    </div>

                                    <!-- Card Body -->
                                    <div class="rd-domain-body">
                                        <div>
                                            <span style="font-size: 10px; font-weight: 900; text-transform: uppercase; color: #64748B; display: block; margin-bottom: 4px;">
                                                <%= Lang.t(request, "Topic &amp; Learning Standard:", "Topik &amp; Standard Pembelajaran:") %>
                                            </span>
                                            <h5 style="font-size: 0.96rem; font-weight: 900; line-height: 1.4;">
                                                <%= card.topic %>
                                            </h5>
                                        </div>

                                        <!-- Rating Scale Indicator (1 - 5) -->
                                        <div class="rd-scale-box">
                                            <div style="display: flex; justify-content: space-between; align-items: center; font-size: 12px; font-weight: 800;">
                                                <span><%= Lang.t(request, "Skill Rating:", "Penarafan Skala Kemahiran:") %></span>
                                                <span style="background: #FFFFFF; border: 1.5px solid #2D3436; padding: 2px 10px; border-radius: 8px; font-weight: 900;">
                                                    <%= Lang.t(request, "Scale", "Skala") %> <%= card.scaleVal %> / 5
                                                </span>
                                            </div>

                                            <div class="rd-scale-bars">
                                                <% for (int lvl = 1; lvl <= 5; lvl++) { %>
                                                    <div class="rd-bar <%= (lvl <= card.scaleVal) ? card.barClass : "" %>"></div>
                                                <% } %>
                                            </div>

                                            <div style="font-size: 11px; font-weight: 700; color: #475569;">
                                                <%= scaleLabel %>
                                            </div>
                                        </div>

                                        <!-- Age Benchmark Status -->
                                        <% if (isBelowTarget) { %>
                                            <div class="rd-status-chip chip-warn">
                                                <span style="flex-shrink: 0; margin-top: 1px;"><%= IconUtil.icon("AlertTriangle", "icon-xs") %></span>
                                                <div>
                                                    <strong style="font-weight: 900; display: block;"><%= Lang.t(request, "Needs More Practice for Age", "Perlu Pengukuhan Umur") %> <%= studentAge %><%= Lang.t(request, "", " Tahun") %></strong>
                                                    <span><%= Lang.t(request, "Standard target: Scale", "Sasaran standard: Skala") %> <%= targetScale %>/5. <%= Lang.t(request, "Regular practice is recommended.", "Latihan berterusan disyorkan.") %></span>
                                                </div>
                                            </div>
                                        <% } else { %>
                                            <div class="rd-status-chip chip-ok">
                                                <span style="flex-shrink: 0; margin-top: 1px;"><%= IconUtil.icon("CheckCircle", "icon-xs") %></span>
                                                <div>
                                                    <strong style="font-weight: 900; display: block;"><%= Lang.t(request, "Meets Target for Age", "Mencapai Sasaran Umur") %> <%= studentAge %><%= Lang.t(request, "", " Tahun") %></strong>
                                                    <span><%= Lang.t(request, "Skills are at the expected level for this age.", "Menguasai kemahiran mengikut piawaian tanda aras umur.") %></span>
                                                </div>
                                            </div>
                                        <% } %>

                                        <!-- Catatan Guru Penilai -->
                                        <div>
                                            <span style="font-size: 11px; font-weight: 900; text-transform: uppercase; color: #64748B; display: flex; align-items: center; gap: 5px; margin-bottom: 6px;">
                                                <%= IconUtil.icon("MessageSquare", "icon-xs") %>
                                                <span><%= Lang.t(request, "Teacher Notes:", "Catatan Guru Penilai:") %></span>
                                            </span>
                                            <div class="rd-notes-box">
                                                "<%= !card.notes.isEmpty()
                                                        ? card.notes
                                                        : Lang.t(request, "Rating:", "Skala Penilaian:") + " " + card.scaleVal + "/5 (" + Lang.status(request, card.status) + "). "
                                                            + (isBelowTarget ? Lang.t(request, "More practice is needed to reach the age target.", "Perlu latihan lagi untuk mencapai sasaran umur.")
                                                                             : Lang.t(request, "Age target met.", "Sasaran umur tercapai.")) %>"
                                            </div>
                                        </div>
                                    </div>
                                </div>
                            <% } %>
                        </div>

                        <!-- KAD BERASINGAN: CADANGAN PENGUKUHAN DI RUMAH -->
                        <div class="rd-recommendation-card" style="margin-top: 22px;">
                            <div class="rd-rec-icon">
                                <%= IconUtil.icon("Lightbulb", "icon-sm") %>
                            </div>
                            <div style="flex-grow: 1;">
                                <div style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px;">
                                    <div>
                                        <h4 style="font-size: 1.05rem; font-weight: 900; color: #2D3436;">
                                            <%= Lang.t(request, "Suggested Activities at Home", "Cadangan Pengukuhan &amp; Perkongsian Aktiviti di Rumah") %>
                                        </h4>
                                    </div>
                                </div>
                                <div class="rd-rec-content-box">
                                    <%= sharedHomeRec %>
                                </div>
                            </div>
                        </div>
                    <% } %>
                </div>

            </div>
        </div>
    </main>
</div>

<jsp:include page="icons.jsp" />
</body>
</html>