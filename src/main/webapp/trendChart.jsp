<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    int[] readingData = (int[]) request.getAttribute("readingData");
    int[] writingData = (int[]) request.getAttribute("writingData");
    int[] countingData = (int[]) request.getAttribute("countingData");

    if (readingData == null) readingData = new int[]{15, 22, 26, 30, 32, 36, 38};
    if (writingData == null) writingData = new int[]{10, 16, 20, 24, 28, 30, 34};
    if (countingData == null) countingData = new int[]{22, 28, 32, 36, 38, 40, 40};

    String[] checkpoints = {"01", "02", "03", "04", "05", "06", "07"};

    int width = 420;
    int height = 260;
    int padLeft = 45;
    int padRight = 25;
    int padTop = 30;
    int padBottom = 40;
    int yMax = 40;
    int yMin = 0;

    double chartWidth = width - padLeft - padRight;
    double chartHeight = height - padTop - padBottom;

    double[] xCoords = new double[checkpoints.length];
    for (int i = 0; i < checkpoints.length; i++) {
        xCoords[i] = padLeft + ((double) i / (checkpoints.length - 1)) * chartWidth;
    }

    StringBuilder sbReading = new StringBuilder();
    StringBuilder sbWriting = new StringBuilder();
    StringBuilder sbCounting = new StringBuilder();

    double[] yReading = new double[checkpoints.length];
    double[] yWriting = new double[checkpoints.length];
    double[] yCounting = new double[checkpoints.length];

    for (int i = 0; i < checkpoints.length; i++) {
        int rClamped = Math.max(yMin, Math.min(yMax, readingData[i]));
        int wClamped = Math.max(yMin, Math.min(yMax, writingData[i]));
        int cClamped = Math.max(yMin, Math.min(yMax, countingData[i]));

        yReading[i] = height - padBottom - ((double) (rClamped - yMin) / (yMax - yMin)) * chartHeight;
        yWriting[i] = height - padBottom - ((double) (wClamped - yMin) / (yMax - yMin)) * chartHeight;
        yCounting[i] = height - padBottom - ((double) (cClamped - yMin) / (yMax - yMin)) * chartHeight;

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
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Trend Chart</title>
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
                <span>Growth Trajectory Checkpoints</span>
            </div>

            <div class="legend-group">
                <div class="legend-item">
                    <span class="legend-dot" style="background-color: #6C5CE7;"></span>
                    <span>Reading</span>
                </div>
                <div class="legend-item">
                    <span class="legend-dot" style="background-color: #FF6B6B;"></span>
                    <span>Writing</span>
                </div>
                <div class="legend-item">
                    <span class="legend-dot" style="background-color: #FF9F43;"></span>
                    <span>Counting</span>
                </div>
            </div>
        </div>

        <div class="canvas-container">
            <svg width="100%" height="100%" viewBox="0 0 <%= width %> <%= height %>" preserveAspectRatio="xMidYMid meet" style="overflow: visible;">

                <!-- Y-Axis Grid & Labels (0, 10, 20, 30, 40) -->
                <%
                   int[] yLabels = {0, 10, 20, 30, 40};
                   for (int val : yLabels) {
                       double y = height - padBottom - ((double) (val - yMin) / (yMax - yMin)) * chartHeight;
                %>
                    <g>
                        <line x1="<%= padLeft %>" y1="<%= y %>" x2="<%= width - padRight %>" y2="<%= y %>"
                              stroke="#E2E8F0" stroke-width="1.2" stroke-dasharray="4 4" />
                        <text x="<%= padLeft - 10 %>" y="<%= y + 3.5 %>" font-size="10" font-weight="700"
                              fill="#64748B" text-anchor="end"><%= val %></text>
                    </g>
                <% } %>

                <!-- X-Axis Checkpoints (01 - 07) -->
                <%
                   for (int i = 0; i < checkpoints.length; i++) {
                       double x = xCoords[i];
                %>
                    <g>
                        <rect x="<%= x - 12 %>" y="<%= height - padBottom + 8 %>" width="24" height="18" rx="4"
                              fill="#F8FAFC" stroke="#E2E8F0" stroke-width="1" />
                        <text x="<%= x %>" y="<%= height - padBottom + 21 %>" font-size="10" font-weight="800"
                              fill="#2D3436" text-anchor="middle"><%= checkpoints[i] %></text>
                    </g>
                <% } %>

                <!-- Paths -->
                <path d="<%= readingPath %>" fill="none" stroke="#6C5CE7" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
                <path d="<%= writingPath %>" fill="none" stroke="#FF6B6B" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
                <path d="<%= countingPath %>" fill="none" stroke="#FF9F43" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />

                <!-- Interactive Dots -->
                <% for (int i = 0; i < checkpoints.length; i++) {
                       double xr = xCoords[i];
                       double yrReading = yReading[i];
                       double yrWriting = yWriting[i];
                       double yrCounting = yCounting[i];
                %>
                    <circle cx="<%= xr %>" cy="<%= yrReading %>" r="3.5" fill="#6C5CE7" stroke="#2D3436" stroke-width="1.5" class="data-dot"
                            onmousemove="showTooltip(event, 'Reading & Phonics', '<%= checkpoints[i] %>', <%= readingData[i] %>)"
                            onmouseout="hideTooltip()" />

                    <circle cx="<%= xr %>" cy="<%= yrWriting %>" r="3.5" fill="#FF6B6B" stroke="#2D3436" stroke-width="1.5" class="data-dot"
                            onmousemove="showTooltip(event, 'Writing & Penmanship', '<%= checkpoints[i] %>', <%= writingData[i] %>)"
                            onmouseout="hideTooltip()" />

                    <circle cx="<%= xr %>" cy="<%= yrCounting %>" r="3.5" fill="#FF9F43" stroke="#2D3436" stroke-width="1.5" class="data-dot"
                            onmousemove="showTooltip(event, 'Counting & Numbers', '<%= checkpoints[i] %>', <%= countingData[i] %>)"
                            onmouseout="hideTooltip()" />
                <% } %>

            </svg>

            <!-- Tooltip Container -->
            <div id="trend-tooltip" class="trend-tooltip">
                <div class="tt-header">
                    <span id="tt-cp"></span>
                    <span class="tt-series" id="tt-series"></span>
                </div>
                <div class="tt-score">Score: <span id="tt-value"></span> / 40 Points</div>
            </div>
        </div>
    </div>

    <script>
        function showTooltip(event, seriesName, checkpoint, value) {
            const tooltip = document.getElementById('trend-tooltip');

            document.getElementById('tt-cp').innerText = 'Checkpoint ' + checkpoint;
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