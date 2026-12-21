<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%
    double[] readingData = (double[]) request.getAttribute("readingData");
    double[] writingData = (double[]) request.getAttribute("writingData");
    double[] countingData = (double[]) request.getAttribute("countingData");
    String[] checkpoints = (String[]) request.getAttribute("weekLabels");
    String[] weekDates = (String[]) request.getAttribute("weekDates");
    Integer recordedWeeksObj = (Integer) request.getAttribute("recordedWeeks");

    if (readingData == null) readingData = new double[]{3.0, -1, -1, -1};
    if (writingData == null) writingData = new double[]{3.0, -1, -1, -1};
    if (countingData == null) countingData = new double[]{4.0, -1, -1, -1};
    if (checkpoints == null) checkpoints = new String[]{"W1", "W2", "W3", "W4"};
    if (weekDates == null) weekDates = new String[]{"Week 1", "Tiada rekod lagi", "Tiada rekod lagi", "Tiada rekod lagi"};
    int recordedWeeks = (recordedWeeksObj != null) ? recordedWeeksObj : 1;

    int count = checkpoints.length;
    int width = 420;
    int height = 260;
    int padLeft = 45;
    int padRight = 25;
    int padTop = 30;
    int padBottom = 40;
    double yMax = 5.0;
    double yMin = 0.0;

    double chartWidth = width - padLeft - padRight;
    double chartHeight = height - padTop - padBottom;

    double[] xCoords = new double[count];
    for (int i = 0; i < count; i++) {
        xCoords[i] = padLeft + ((double) i / (count - 1)) * chartWidth;
    }

    StringBuilder sbReading = new StringBuilder();
    StringBuilder sbWriting = new StringBuilder();
    StringBuilder sbCounting = new StringBuilder();

    double[] yReading = new double[count];
    double[] yWriting = new double[count];
    double[] yCounting = new double[count];

    for (int i = 0; i < recordedWeeks; i++) {
        double rClamped = Math.max(yMin, Math.min(yMax, readingData[i]));
        double wClamped = Math.max(yMin, Math.min(yMax, writingData[i]));
        double cClamped = Math.max(yMin, Math.min(yMax, countingData[i]));

        yReading[i] = height - padBottom - ((rClamped - yMin) / (yMax - yMin)) * chartHeight;
        yWriting[i] = height - padBottom - ((wClamped - yMin) / (yMax - yMin)) * chartHeight;
        yCounting[i] = height - padBottom - ((cClamped - yMin) / (yMax - yMin)) * chartHeight;

        String prefix = (i == 0) ? "M " : "L ";
        sbReading.append(prefix).append(xCoords[i]).append(" ").append(yReading[i]).append(" ");
        sbWriting.append(prefix).append(xCoords[i]).append(" ").append(yWriting[i]).append(" ");
        sbCounting.append(prefix).append(xCoords[i]).append(" ").append(yCounting[i]).append(" ");
    }

    String readingPath = sbReading.toString();
    String writingPath = sbWriting.toString();
    String countingPath = sbCounting.toString();
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Trend Chart", "Carta Trend") %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/trendChart.css">
</head>
<body>

    <div class="trend-card">

        <div class="trend-header">
            <div class="trend-title-group">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#10B981" stroke-width="2.5">
                    <polyline points="23 6 13.5 15.5 8.5 10.5 1 18"></polyline>
                    <polyline points="17 6 23 6 23 12"></polyline>
                </svg>
                <span><%= Lang.t(request, "Weekly Growth Trajectory", "Perkembangan Setiap Minggu") %></span>
            </div>

            <div class="legend-group">
                <div class="legend-item">
                    <span class="legend-dot" style="background-color: #6C5CE7;"></span>
                    <span><%= Lang.t(request, "Reading", "Membaca") %></span>
                </div>
                <div class="legend-item">
                    <span class="legend-dot" style="background-color: #FF6B6B;"></span>
                    <span><%= Lang.t(request, "Writing", "Menulis") %></span>
                </div>
                <div class="legend-item">
                    <span class="legend-dot" style="background-color: #FF9F43;"></span>
                    <span><%= Lang.t(request, "Counting", "Mengira") %></span>
                </div>
            </div>
        </div>

        <div class="canvas-container">
            <svg width="100%" height="100%" viewBox="0 0 <%= width %> <%= height %>" preserveAspectRatio="xMidYMid meet" style="overflow: visible;">

                <!-- Y-Axis Grid & Labels (Rating Scale 0 - 5) -->
                <%
                   for (int val = 0; val <= 5; val++) {
                       double y = height - padBottom - ((double) (val - yMin) / (yMax - yMin)) * chartHeight;
                %>
                    <g>
                        <line x1="<%= padLeft %>" y1="<%= y %>" x2="<%= width - padRight %>" y2="<%= y %>"
                              stroke="#E2E8F0" stroke-width="1.2" stroke-dasharray="4 4" />
                        <text x="<%= padLeft - 10 %>" y="<%= y + 3.5 %>" font-size="10" font-weight="700"
                              fill="#64748B" text-anchor="end"><%= val %></text>
                    </g>
                <% } %>

                <!-- X-Axis Weekly Pills (W1 - W4+) -->
                <%
                   for (int i = 0; i < count; i++) {
                       double x = xCoords[i];
                       boolean hasData = (i < recordedWeeks);
                %>
                    <g>
                        <rect x="<%= x - 15 %>" y="<%= height - padBottom + 8 %>" width="30" height="18" rx="5"
                              fill="<%= hasData ? "#FEF9C3" : "#F8FAFC" %>"
                              stroke="<%= hasData ? "#2D3436" : "#CBD5E1" %>" stroke-width="1.2" />
                        <text x="<%= x %>" y="<%= height - padBottom + 20.5 %>" font-size="9.5" font-weight="800"
                              fill="<%= hasData ? "#2D3436" : "#94A3B8" %>" text-anchor="middle"><%= checkpoints[i] %></text>
                    </g>
                <% } %>

                <!-- Paths (lukis garis jika ada 2 minggu atau lebih) -->
                <% if (recordedWeeks > 1) { %>
                    <path d="<%= readingPath %>" fill="none" stroke="#6C5CE7" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
                    <path d="<%= writingPath %>" fill="none" stroke="#FF6B6B" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
                    <path d="<%= countingPath %>" fill="none" stroke="#FF9F43" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
                <% } %>

                <!-- Interactive Dots (dengan anjakan kecil jika rating sama supaya tidak bertindih) -->
                <% for (int i = 0; i < recordedWeeks; i++) {
                       double baseX = xCoords[i];
                       double yrReading = yReading[i];
                       double yrWriting = yWriting[i];
                       double yrCounting = yCounting[i];

                       double xR = baseX;
                       double xW = baseX;
                       double xC = baseX;

                       // Jika rating sama pada minggu tersebut, jarakkan sedikit secara mendatar
                       if (Math.abs(readingData[i] - writingData[i]) < 0.05) {
                           xR -= 5;
                           xW += 5;
                       }
                       if (Math.abs(countingData[i] - readingData[i]) < 0.05 && Math.abs(countingData[i] - writingData[i]) < 0.05) {
                           xR = baseX - 7;
                           xW = baseX;
                           xC = baseX + 7;
                       } else if (Math.abs(countingData[i] - writingData[i]) < 0.05) {
                           xC += 5;
                       } else if (Math.abs(countingData[i] - readingData[i]) < 0.05) {
                           xC -= 5;
                       }

                       String wkLabel = checkpoints[i] + " (" + weekDates[i] + ")";
                %>
                    <circle cx="<%= xR %>" cy="<%= yrReading %>" r="4.2" fill="#6C5CE7" stroke="#2D3436" stroke-width="1.5" class="data-dot"
                            onmousemove="showTooltip(event, '<%= Lang.t(request, "Reading & Phonics", "Membaca & Fonik") %>', '<%= wkLabel %>', '<%= readingData[i] %>')"
                            onmouseout="hideTooltip()" />

                    <circle cx="<%= xW %>" cy="<%= yrWriting %>" r="4.2" fill="#FF6B6B" stroke="#2D3436" stroke-width="1.5" class="data-dot"
                            onmousemove="showTooltip(event, '<%= Lang.t(request, "Writing & Penmanship", "Menulis & Tulisan Tangan") %>', '<%= wkLabel %>', '<%= writingData[i] %>')"
                            onmouseout="hideTooltip()" />

                    <circle cx="<%= xC %>" cy="<%= yrCounting %>" r="4.2" fill="#FF9F43" stroke="#2D3436" stroke-width="1.5" class="data-dot"
                            onmousemove="showTooltip(event, '<%= Lang.t(request, "Counting & Numbers", "Mengira & Nombor") %>', '<%= wkLabel %>', '<%= countingData[i] %>')"
                            onmouseout="hideTooltip()" />
                <% } %>

            </svg>

            <!-- Tooltip Container -->
            <div id="trend-tooltip" class="trend-tooltip">
                <div class="tt-header">
                    <span id="tt-cp"></span>
                    <span class="tt-series" id="tt-series"></span>
                </div>
                <div class="tt-score"><%= Lang.t(request, "Rating: Scale", "Penilaian: Skala") %> <span id="tt-value"></span> / 5</div>
            </div>
        </div>
    </div>

    <script>
        function showTooltip(event, seriesName, weekInfo, value) {
            const tooltip = document.getElementById('trend-tooltip');

            document.getElementById('tt-cp').innerText = weekInfo;
            document.getElementById('tt-series').innerText = '(' + seriesName + ')';
            document.getElementById('tt-value').innerText = value;

            const container = document.querySelector('.canvas-container');
            const containerRect = container.getBoundingClientRect();

            const relativeX = event.clientX - containerRect.left;
            const relativeY = event.clientY - containerRect.top;

            tooltip.style.left = relativeX + 'px';
            tooltip.style.top = relativeY + 'px';
            tooltip.classList.add('show');
        }

        function hideTooltip() {
            document.getElementById('trend-tooltip').classList.remove('show');
        }
    </script>
</body>
</html>