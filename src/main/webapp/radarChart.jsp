<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="bean.Student"%>
<%@ page import="java.util.ArrayList"%>
<%@ page import="java.util.HashMap"%>
<%@ page import="java.util.List"%>
<%@ page import="java.util.Locale"%>

<%!
    private String escHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;");
    }

    private String triPt(double scaleVal, double cx, double cy, double R, double angleRad) {
        double clamped = Math.max(0.0, Math.min(5.0, scaleVal));
        double r = (clamped / 5.0) * R;
        double x = cx + r * Math.cos(angleRad);
        double y = cy + r * Math.sin(angleRad);
        return String.format(Locale.US, "%.1f,%.1f", x, y);
    }

    private double triX(double scaleVal, double cx, double R, double angleRad) {
        double clamped = Math.max(0.0, Math.min(5.0, scaleVal));
        double r = (clamped / 5.0) * R;
        return cx + r * Math.cos(angleRad);
    }

    private double triY(double scaleVal, double cy, double R, double angleRad) {
        double clamped = Math.max(0.0, Math.min(5.0, scaleVal));
        double r = (clamped / 5.0) * R;
        return cy + r * Math.sin(angleRad);
    }
%>

<%
    Boolean isAdminModeObj = (Boolean) request.getAttribute("isAdminMode");
    boolean isAdminMode = (isAdminModeObj != null && isAdminModeObj)
            || "admin".equalsIgnoreCase(request.getParameter("mode"));

    String errorMessage = (String) request.getAttribute("errorMessage");

    // Koordinat Segitiga Radar
    double cx = 210.0, cy = 165.0, R = 108.0;
    double a0 = -Math.PI / 2.0;                  // Atas: Membaca
    double a1 = a0 + (2.0 * Math.PI / 3.0);      // Bawah Kanan: Menulis
    double a2 = a1 + (2.0 * Math.PI / 3.0);      // Bawah Kiri: Mengira

    // =========================================================
    // DATA MOD ADMIN
    // =========================================================
    List radarSeries = (List) request.getAttribute("radarSeries");
    if (radarSeries == null) radarSeries = new ArrayList();

    if (isAdminMode && radarSeries.isEmpty()) {
        HashMap r1 = new HashMap();
        r1.put("shortName", "5B"); r1.put("read", 3.8); r1.put("write", 3.8); r1.put("count", 4.0);
        r1.put("stroke", "#D97706"); r1.put("fill", "rgba(251, 191, 36, 0.24)"); r1.put("shape", "triangle");
        radarSeries.add(r1);

        HashMap r2 = new HashMap();
        r2.put("shortName", "6C"); r2.put("read", 5.0); r2.put("write", 4.0); r2.put("count", 5.0);
        r2.put("stroke", "#6D28D9"); r2.put("fill", "rgba(124, 58, 237, 0.22)"); r2.put("shape", "circle");
        radarSeries.add(r2);
    }

    List readBreakdown = new ArrayList();
    List writeBreakdown = new ArrayList();
    List countBreakdown = new ArrayList();
    if (isAdminMode) {
        for (Object obj : radarSeries) {
            HashMap sr = (HashMap) obj;
            String sn = (String) sr.get("shortName");
            readBreakdown.add(sn + " " + String.format(Locale.US, "%.1f", (Double) sr.get("read")));
            writeBreakdown.add(sn + " " + String.format(Locale.US, "%.1f", (Double) sr.get("write")));
            countBreakdown.add(sn + " " + String.format(Locale.US, "%.1f", (Double) sr.get("count")));
        }
    }

    // =========================================================
    // DATA MOD MURID (INDIVIDU)
    // =========================================================
    Student radarStudent = (Student) request.getAttribute("student");
    if (radarStudent == null) {
        radarStudent = (Student) request.getAttribute("currentStudent");
    }

    Integer readingScaleObj = (Integer) request.getAttribute("readingScale");
    Integer writingScaleObj = (Integer) request.getAttribute("writingScale");
    Integer countingScaleObj = (Integer) request.getAttribute("countingScale");
    Integer targetScaleObj = (Integer) request.getAttribute("targetScale");

    Double classReadingObj = (Double) request.getAttribute("classReadingRadar");
    Double classWritingObj = (Double) request.getAttribute("classWritingRadar");
    Double classCountingObj = (Double) request.getAttribute("classCountingRadar");

    int readingScale = (readingScaleObj != null) ? readingScaleObj : 0;
    int writingScale = (writingScaleObj != null) ? writingScaleObj : 0;
    int countingScale = (countingScaleObj != null) ? countingScaleObj : 0;
    int targetScale = (targetScaleObj != null && targetScaleObj > 0) ? targetScaleObj : 4;

    double classReading = (classReadingObj != null) ? classReadingObj : 0;
    double classWriting = (classWritingObj != null) ? classWritingObj : 0;
    double classCounting = (classCountingObj != null) ? classCountingObj : 0;

    int studentAge = (radarStudent != null && radarStudent.getStudentAge() != null && radarStudent.getStudentAge() > 0)
            ? radarStudent.getStudentAge() : 5;
    String studentName = (radarStudent != null && radarStudent.getStudentName() != null)
            ? radarStudent.getStudentName() : "Lily";

    boolean noRecord = readingScale == 0 && writingScale == 0 && countingScale == 0;
    List gapDomains = new ArrayList();
    if (!isAdminMode && !noRecord) {
        if (readingScale < targetScale) gapDomains.add(Lang.t(request, "Reading (Scale ", "Membaca (Skala ") + readingScale + "/5)");
        if (writingScale < targetScale) gapDomains.add(Lang.t(request, "Writing (Scale ", "Menulis (Skala ") + writingScale + "/5)");
        if (countingScale < targetScale) gapDomains.add(Lang.t(request, "Counting (Scale ", "Mengira (Skala ") + countingScale + "/5)");
    }

    String skala = Lang.t(request, "Scale", "Skala");
    boolean hasGap = !gapDomains.isEmpty();
    int gapCount = gapDomains.size();

    double rValReading = readingScale * 2.0;
    double rValWriting = writingScale * 2.0;
    double rValCounting = countingScale * 2.0;
    double rValTarget = targetScale * 2.0;

    double xT0 = cx + (rValTarget / 10.0) * R * Math.cos(a0), yT0 = cy + (rValTarget / 10.0) * R * Math.sin(a0);
    double xT1 = cx + (rValTarget / 10.0) * R * Math.cos(a1), yT1 = cy + (rValTarget / 10.0) * R * Math.sin(a1);
    double xT2 = cx + (rValTarget / 10.0) * R * Math.cos(a2), yT2 = cy + (rValTarget / 10.0) * R * Math.sin(a2);

    double xC0 = cx + (classReading / 10.0) * R * Math.cos(a0), yC0 = cy + (classReading / 10.0) * R * Math.sin(a0);
    double xC1 = cx + (classWriting / 10.0) * R * Math.cos(a1), yC1 = cy + (classWriting / 10.0) * R * Math.sin(a1);
    double xC2 = cx + (classCounting / 10.0) * R * Math.cos(a2), yC2 = cy + (classCounting / 10.0) * R * Math.sin(a2);

    double xS0 = cx + (rValReading / 10.0) * R * Math.cos(a0), yS0 = cy + (rValReading / 10.0) * R * Math.sin(a0);
    double xS1 = cx + (rValWriting / 10.0) * R * Math.cos(a1), yS1 = cy + (rValWriting / 10.0) * R * Math.sin(a1);
    double xS2 = cx + (rValCounting / 10.0) * R * Math.cos(a2), yS2 = cy + (rValCounting / 10.0) * R * Math.sin(a2);

    String targetPts = String.format(Locale.US, "%.1f,%.1f %.1f,%.1f %.1f,%.1f", xT0, yT0, xT1, yT1, xT2, yT2);
    String classPts = String.format(Locale.US, "%.1f,%.1f %.1f,%.1f %.1f,%.1f", xC0, yC0, xC1, yC1, xC2, yC2);
    String studentPts = String.format(Locale.US, "%.1f,%.1f %.1f,%.1f %.1f,%.1f", xS0, yS0, xS1, yS1, xS2, yS2);
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/radarChart.css?v=3">
</head>
<body>

<div class="nb-radar-card" id="radar-chart-card">

    <% if (isAdminMode) { %>
        <!-- ===================================================== -->
        <!-- PAPARAN ADMIN: RADAR PENGUASAAN 3 TERAS MENGIKUT KELAS -->
        <!-- ===================================================== -->
        <div class="admin-radar-header">
            <div class="admin-radar-title-row">
                <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="#2D3436" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10"></circle>
                    <circle cx="12" cy="12" r="6"></circle>
                    <circle cx="12" cy="12" r="2"></circle>
                </svg>
                <span><%= Lang.t(request, "Mastery of the 3 core areas by class", "Radar penguasaan 3 teras mengikut kelas") %></span>
            </div>

            <div>
                <span class="week-pill-badge"><%= Lang.t(request, "ALL RECORDS", "SEMUA REKOD") %></span>
            </div>

            <div class="admin-legend-row">
                <button type="button" id="btnAdminTarget" class="series-btn active-admin-target" onclick="toggleAdminSeries('polyAdminTarget', 'btnAdminTarget', 'active-admin-target')">
                    <span style="font-weight: 900; color: #2D3436;">---</span>
                    <span><%= Lang.t(request, "Age 5 target (Scale 4)", "Sasaran umur 5 tahun (Skala 4)") %></span>
                </button>

                <% for (int i = 0; i < radarSeries.size(); i++) {
                    HashMap sr = (HashMap) radarSeries.get(i);
                    String shape = (String) sr.get("shape");
                    String sym = "▲";
                    if ("circle".equals(shape)) sym = "●";
                    else if ("square".equals(shape)) sym = "■";
                    else if ("diamond".equals(shape)) sym = "◆";
                    String polyId = "polyClass_" + i;
                    String btnId = "btnClass_" + i;
                %>
                    <button type="button" id="<%= btnId %>" class="series-btn active-admin-class" onclick="toggleAdminSeries('<%= polyId %>', '<%= btnId %>', 'active-admin-class')">
                        <span style="color: <%= sr.get("stroke") %>; font-size: 0.78rem;"><%= sym %></span>
                        <span><%= Lang.t(request, "Class", "Kelas") %> <%= escHtml((String) sr.get("shortName")) %></span>
                    </button>
                <% } %>
            </div>
        </div>

        <!-- SVG RADAR ADMIN -->
        <div style="position: relative; display: flex; align-items: center; justify-content: center; width: 100%; flex-grow: 1;">
            <svg viewBox="0 0 420 265" style="width: 100%; max-width: 440px; height: auto; overflow: visible;">
                <% for (int lvl = 5; lvl >= 1; lvl--) {
                    String rPts = triPt(lvl, cx, cy, R, a0) + " " + triPt(lvl, cx, cy, R, a1) + " " + triPt(lvl, cx, cy, R, a2);
                %>
                    <polygon points="<%= rPts %>" fill="<%= (lvl % 2 == 1) ? "#F8FAFC" : "#FFFFFF" %>" stroke="#CBD5E1" stroke-width="1.3" />
                <% } %>

                <!-- Radial Spokes -->
                <line x1="<%= cx %>" y1="<%= cy %>" x2="<%= cx + R * Math.cos(a0) %>" y2="<%= cy + R * Math.sin(a0) %>" stroke="#CBD5E1" stroke-width="1.4" />
                <line x1="<%= cx %>" y1="<%= cy %>" x2="<%= cx + R * Math.cos(a1) %>" y2="<%= cy + R * Math.sin(a1) %>" stroke="#CBD5E1" stroke-width="1.4" />
                <line x1="<%= cx %>" y1="<%= cy %>" x2="<%= cx + R * Math.cos(a2) %>" y2="<%= cy + R * Math.sin(a2) %>" stroke="#CBD5E1" stroke-width="1.4" />

                <!-- Scale Labels 1..4 -->
                <% for (int lvl = 1; lvl <= 4; lvl++) { %>
                    <text x="<%= cx + 5 %>" y="<%= triY(lvl, cy, R, a0) + 3 %>" font-size="8.5" fill="#64748B" font-weight="800"><%= lvl %></text>
                <% } %>

                <!-- Target Polygon (Skala 4) -->
                <polygon id="polyAdminTarget"
                         points="<%= triPt(4, cx, cy, R, a0) %> <%= triPt(4, cx, cy, R, a1) %> <%= triPt(4, cx, cy, R, a2) %>"
                         fill="rgba(251, 191, 36, 0.08)" stroke="#F59E0B" stroke-width="2.2" stroke-dasharray="4 3" />

                <!-- Class Polygons -->
                <% for (int i = 0; i < radarSeries.size(); i++) {
                    HashMap sr = (HashMap) radarSeries.get(i);
                    double rVal = (Double) sr.get("read");
                    double wVal = (Double) sr.get("write");
                    double cVal = (Double) sr.get("count");
                    String stroke = (String) sr.get("stroke");
                    String fill = (String) sr.get("fill");
                    String polyId = "polyClass_" + i;
                    String pts = triPt(rVal, cx, cy, R, a0) + " " + triPt(wVal, cx, cy, R, a1) + " " + triPt(cVal, cx, cy, R, a2);
                %>
                    <g id="<%= polyId %>">
                        <polygon points="<%= pts %>" fill="<%= fill %>" stroke="<%= stroke %>" stroke-width="2.4" />
                        <circle class="vertex-dot" cx="<%= triX(rVal, cx, R, a0) %>" cy="<%= triY(rVal, cy, R, a0) %>" r="4.5" fill="<%= stroke %>" stroke="#2D3436" stroke-width="1.5" />
                        <circle class="vertex-dot" cx="<%= triX(wVal, cx, R, a1) %>" cy="<%= triY(wVal, cy, R, a1) %>" r="4.5" fill="<%= stroke %>" stroke="#2D3436" stroke-width="1.5" />
                        <circle class="vertex-dot" cx="<%= triX(cVal, cx, R, a2) %>" cy="<%= triY(cVal, cy, R, a2) %>" r="4.5" fill="<%= stroke %>" stroke="#2D3436" stroke-width="1.5" />
                    </g>
                <% } %>

                <!-- 1. Membaca (Atas) -->
                <g>
                    <text x="<%= cx %>" y="<%= cy - R - 22 %>" font-size="12" font-weight="900" fill="#2D3436" text-anchor="middle">1. <%= Lang.t(request, "Reading", "Membaca") %></text>
                    <text x="<%= cx %>" y="<%= cy - R - 8 %>" font-size="9.5" font-weight="800" fill="#6D28D9" text-anchor="middle">
                        <%= escHtml(String.join(" · ", readBreakdown)) %>
                    </text>
                </g>

                <!-- 2. Menulis (Bawah Kanan) -->
                <g>
                    <text x="<%= cx + (R + 16) * Math.cos(a1) %>" y="<%= cy + (R + 16) * Math.sin(a1) + 4 %>" font-size="12" font-weight="900" fill="#2D3436" text-anchor="start">2. <%= Lang.t(request, "Writing", "Menulis") %></text>
                    <text x="<%= cx + (R + 16) * Math.cos(a1) %>" y="<%= cy + (R + 16) * Math.sin(a1) + 18 %>" font-size="9.5" font-weight="800" fill="#D97706" text-anchor="start">
                        <%= escHtml(String.join(" · ", writeBreakdown)) %>
                    </text>
                </g>

                <!-- 3. Mengira (Bawah Kiri) -->
                <g>
                    <text x="<%= cx + (R + 16) * Math.cos(a2) %>" y="<%= cy + (R + 16) * Math.sin(a2) + 4 %>" font-size="12" font-weight="900" fill="#2D3436" text-anchor="end">3. <%= Lang.t(request, "Counting", "Mengira") %></text>
                    <text x="<%= cx + (R + 16) * Math.cos(a2) %>" y="<%= cy + (R + 16) * Math.sin(a2) + 18 %>" font-size="9.5" font-weight="800" fill="#0F766E" text-anchor="end">
                        <%= escHtml(String.join(" · ", countBreakdown)) %>
                    </text>
                </g>
            </svg>
        </div>

        <div class="radar-admin-footnote">
            <%= Lang.t(request, "Scale 1 to 5. Each class shows the average of all assessed students.", "Skala 1 hingga 5. Setiap kelas ialah purata semua murid yang telah dinilai.") %>
        </div>

    <% } else { %>
        <!-- ===================================================== -->
        <!-- PAPARAN MURID SEDIA ADA (TIDAK DIUBAH)                -->
        <!-- ===================================================== -->
        <div style="display: flex; flex-direction: column; gap: 8px; border-bottom: 1.5px solid #F1F5F9; padding-bottom: 10px;">
            <div style="display: flex; align-items: center; gap: 8px;">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#6C5CE7" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10"></circle>
                    <polygon points="16.24 7.76 14.12 14.12 7.76 16.24 9.88 9.88 16.24 7.76"></polygon>
                </svg>
                <span style="font-weight: 900; font-size: 0.95rem; color: #2D3436;">
                    <%= Lang.t(request, "Core Skills Radar: Reading, Writing &amp; Counting", "Radar Penguasaan 3 Teras: Membaca, Menulis &amp; Mengira") %>
                </span>
            </div>

            <div style="display: flex; align-items: center; gap: 8px; flex-wrap: wrap;">
                <button type="button" id="btnTarget" class="series-btn active-target" onclick="toggleSeries('target')">
                    <span class="series-dot" style="background-color: #10B981;"></span>
                    <span><%= Lang.t(request, "Age", "Sasaran Umur") %> <%= studentAge %><%= Lang.t(request, " Target", "th") %> (<%= skala %> <%= targetScale %>)</span>
                </button>

                <button type="button" id="btnClass" class="series-btn active-class" onclick="toggleSeries('class')">
                    <span class="series-dot" style="background-color: #7C3AED;"></span>
                    <span><%= Lang.t(request, "Class Average", "Purata Kelas") %></span>
                </button>

                <button type="button" id="btnStudent" class="series-btn active-student" onclick="toggleSeries('student')">
                    <span class="series-dot" style="background-color: #FF9F43;"></span>
                    <span><%= studentName %> (<%= Lang.t(request, "Recorded", "Direkod") %>)</span>
                </button>
            </div>
        </div>

        <div style="position: relative; display: flex; align-items: center; justify-content: center; width: 100%; flex-grow: 1;">
            <svg viewBox="0 0 420 265" style="width: 100%; max-width: 440px; height: auto; overflow: visible;">
                <% for (int lvl = 2; lvl <= 10; lvl += 2) {
                    double rL = (lvl / 10.0) * R;
                    String rPts = String.format(Locale.US, "%.1f,%.1f %.1f,%.1f %.1f,%.1f",
                            cx + rL * Math.cos(a0), cy + rL * Math.sin(a0),
                            cx + rL * Math.cos(a1), cy + rL * Math.sin(a1),
                            cx + rL * Math.cos(a2), cy + rL * Math.sin(a2));
                %>
                    <g>
                        <polygon points="<%= rPts %>" fill="<%= (lvl % 4 == 0) ? "#FAFAFA" : "none" %>" stroke="#CBD5E1" stroke-width="1.3" stroke-dasharray="<%= (lvl == 10) ? "none" : "3 3" %>" />
                        <text x="<%= cx + 6 %>" y="<%= cy - rL + 3 %>" font-size="9" fill="#64748B" font-weight="800">
                            <%= skala %> <%= lvl / 2 %>
                        </text>
                    </g>
                <% } %>

                <line x1="<%= cx %>" y1="<%= cy %>" x2="<%= cx + R * Math.cos(a0) %>" y2="<%= cy + R * Math.sin(a0) %>" stroke="#CBD5E1" stroke-width="1.5" />
                <line x1="<%= cx %>" y1="<%= cy %>" x2="<%= cx + R * Math.cos(a1) %>" y2="<%= cy + R * Math.sin(a1) %>" stroke="#CBD5E1" stroke-width="1.5" />
                <line x1="<%= cx %>" y1="<%= cy %>" x2="<%= cx + R * Math.cos(a2) %>" y2="<%= cy + R * Math.sin(a2) %>" stroke="#CBD5E1" stroke-width="1.5" />

                <polygon id="polyStudent" points="<%= studentPts %>" fill="rgba(255, 159, 67, 0.42)" stroke="#FF9F43" stroke-width="3" />
                <polygon id="polyClass" points="<%= classPts %>" fill="rgba(108, 92, 231, 0.16)" stroke="#6C5CE7" stroke-width="2.4" />
                <polygon id="polyTarget" points="<%= targetPts %>" fill="rgba(9, 132, 227, 0.10)" stroke="#0984E3" stroke-width="2.4" stroke-dasharray="4 3" />

                <circle class="vertex-dot" cx="<%= xS0 %>" cy="<%= yS0 %>" r="5.5" fill="#FF9F43" stroke="#2D3436" stroke-width="2" />
                <circle class="vertex-dot" cx="<%= xS1 %>" cy="<%= yS1 %>" r="5.5" fill="#FF9F43" stroke="#2D3436" stroke-width="2" />
                <circle class="vertex-dot" cx="<%= xS2 %>" cy="<%= yS2 %>" r="5.5" fill="#FF9F43" stroke="#2D3436" stroke-width="2" />

                <g>
                    <text x="<%= cx %>" y="<%= cy - R - 20 %>" font-size="12" font-weight="900" fill="#4F46E5" text-anchor="middle">1. <%= Lang.t(request, "Reading", "Membaca") %></text>
                    <text x="<%= cx %>" y="<%= cy - R - 7 %>" font-size="10" font-weight="800" fill="<%= readingScale >= targetScale ? "#059669" : "#DC2626" %>" text-anchor="middle">
                        <%= skala %> <%= readingScale %>/5 (<%= readingScale * 20 %>%)
                    </text>
                </g>
                <g>
                    <text x="<%= cx + (R + 18) * Math.cos(a1) %>" y="<%= cy + (R + 18) * Math.sin(a1) + 4 %>" font-size="12" font-weight="900" fill="#2D3436" text-anchor="start">2. <%= Lang.t(request, "Writing", "Menulis") %></text>
                    <text x="<%= cx + (R + 18) * Math.cos(a1) %>" y="<%= cy + (R + 18) * Math.sin(a1) + 17 %>" font-size="10" font-weight="800" fill="<%= writingScale >= targetScale ? "#059669" : "#DC2626" %>" text-anchor="start">
                        <%= skala %> <%= writingScale %>/5 (<%= writingScale * 20 %>%)
                    </text>
                </g>
                <g>
                    <text x="<%= cx + (R + 18) * Math.cos(a2) %>" y="<%= cy + (R + 18) * Math.sin(a2) + 4 %>" font-size="12" font-weight="900" fill="#2D3436" text-anchor="end">3. <%= Lang.t(request, "Counting", "Mengira") %></text>
                    <text x="<%= cx + (R + 18) * Math.cos(a2) %>" y="<%= cy + (R + 18) * Math.sin(a2) + 17 %>" font-size="10" font-weight="800" fill="<%= countingScale >= targetScale ? "#059669" : "#DC2626" %>" text-anchor="end">
                        <%= skala %> <%= countingScale %>/5 (<%= countingScale * 20 %>%)
                    </text>
                </g>
            </svg>
        </div>

        <div>
            <% if (errorMessage != null && !errorMessage.trim().isEmpty()) { %>
                <div class="alert-box alert-warning">
                    <div><strong>Status Database:</strong> <%= errorMessage %></div>
                </div>
            <% } else if (noRecord) { %>
                <div class="alert-box alert-warning">
                    <div><strong><%= Lang.t(request, "No assessment yet.", "Belum ada penilaian.") %></strong> <%= Lang.t(request, "The scores will appear after the teacher records the first assessment.", "Skor akan dipaparkan selepas guru merekod penilaian pertama.") %></div>
                </div>
            <% } else if (hasGap) { %>
                <div class="alert-box alert-warning">
                    <div style="width: 32px; height: 32px; background: #FFD02C; border-radius: 10px; border: 2px solid #2D3436; display: flex; align-items: center; justify-content: center; flex-shrink: 0; margin-top: 2px;">
                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#2D3436" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
                            <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"></path>
                            <line x1="12" y1="9" x2="12" y2="13"></line>
                            <line x1="12" y1="17" x2="12.01" y2="17"></line>
                        </svg>
                    </div>
                    <div>
                        <div style="display: flex; gap: 8px; align-items: center; flex-wrap: wrap;">
                            <strong style="color: #78350F; font-size: 0.76rem; text-transform: uppercase;">
                                <%= Lang.t(request, "AGE", "AMARAN SASARAN UMUR") %> <%= studentAge %> <%= Lang.t(request, "TARGET ALERT", "TAHUN") %>
                            </strong>
                            <span style="background: #FDE68A; color: #92400E; border: 1px solid #F59E0B; font-size: 0.65rem; font-weight: 900; padding: 1px 8px; border-radius: 999px;">
                                <%= Lang.t(request, "Needs Support", "Perlu Bimbingan") %> (<%= gapCount %> <%= Lang.t(request, "Area(s)", "Domain") %>)
                            </span>
                        </div>
                        <p style="color: #92400E; margin-top: 3px; font-weight: 600;">
                            <%= Lang.t(request, "For age", "Bagi umur") %> <strong><%= studentAge %> <%= Lang.t(request, "years", "tahun") %></strong>, <%= Lang.t(request, "the standard target is", "sasaran standard ialah") %> <strong><%= skala %> <%= targetScale %></strong>.
                            <%= Lang.t(request, "Areas below target:", "Domain di bawah sasaran:") %> <strong style="text-decoration: underline;"><%= String.join(", ", gapDomains) %></strong>. <%= Lang.t(request, "Teachers and parents can now work on these together.", "Makluman aktif telah diselaraskan untuk tindakan bersama guru &amp; ibu bapa.") %>
                        </p>
                    </div>
                </div>
            <% } else { %>
                <div class="alert-box alert-success">
                    <div style="width: 32px; height: 32px; background: #34D399; border-radius: 10px; border: 2px solid #2D3436; display: flex; align-items: center; justify-content: center; flex-shrink: 0;">
                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#2D3436" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
                            <polyline points="20 6 9 17 4 12"></polyline>
                        </svg>
                    </div>
                    <div>
                        <strong style="color: #065F46; font-size: 0.78rem;">
                            <%= Lang.t(request, "Well done! Age", "Tahniah! Sasaran Umur") %> <%= studentAge %> <%= Lang.t(request, "Target Achieved:", "Tahun Tercapai:") %>
                        </strong>
                        <span style="color: #047857; font-weight: 600; margin-left: 4px;">
                            <%= Lang.t(request, "All 3 core areas (Reading, Writing, Counting) meet or exceed", "Semua 3 domain teras (Membaca, Menulis, Mengira) memenuhi atau melebihi") %> <strong><%= skala %> <%= targetScale %></strong>.
                        </span>
                    </div>
                </div>
            <% } %>
        </div>
    <% } %>

</div>

<script>
    function toggleSeries(seriesType) {
        var poly, btn, activeClass;
        if (seriesType === 'target') {
            poly = document.getElementById('polyTarget');
            btn = document.getElementById('btnTarget');
            activeClass = 'active-target';
        } else if (seriesType === 'class') {
            poly = document.getElementById('polyClass');
            btn = document.getElementById('btnClass');
            activeClass = 'active-class';
        } else {
            poly = document.getElementById('polyStudent');
            btn = document.getElementById('btnStudent');
            activeClass = 'active-student';
        }

        if (poly && poly.style.display === 'none') {
            poly.style.display = 'block';
            btn.classList.add(activeClass);
            btn.style.opacity = '1';
        } else if (poly) {
            poly.style.display = 'none';
            btn.classList.remove(activeClass);
            btn.style.opacity = '0.4';
        }
    }

    function toggleAdminSeries(targetId, btnId, activeClass) {
        var el = document.getElementById(targetId);
        var btn = document.getElementById(btnId);
        if (!el || !btn) return;

        if (el.style.display === 'none') {
            el.style.display = '';
            btn.classList.add(activeClass);
            btn.style.opacity = '1';
        } else {
            el.style.display = 'none';
            btn.classList.remove(activeClass);
            btn.style.opacity = '0.45';
        }
    }
</script>
</body>
</html>