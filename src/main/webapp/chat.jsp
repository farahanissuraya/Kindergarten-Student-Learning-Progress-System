<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="bean.Chat"%>
<%@ page import="util.IconUtil"%>
<%@ page import="java.util.List"%>
<%@ page import="java.util.HashMap"%>
<%@ page import="java.sql.Timestamp"%>
<%@ page import="java.text.SimpleDateFormat"%>

<%
    List<Chat> chatHistory = (List<Chat>) request.getAttribute("chatHistory");
    List<HashMap<String, Object>> contactList = (List<HashMap<String, Object>>) request.getAttribute("contactList");

    String currentRole = (request.getAttribute("senderRole") != null)
                         ? request.getAttribute("senderRole").toString()
                         : "Parent";
    boolean isTeacherView = "Teacher".equalsIgnoreCase(currentRole);

    int activeParentID = (request.getAttribute("parentID") != null) ? (int) request.getAttribute("parentID") : 0;
    int activeTeacherID = (request.getAttribute("teacherID") != null) ? (int) request.getAttribute("teacherID") : 0;

    String pName = (request.getAttribute("parentName") != null && !request.getAttribute("parentName").toString().isEmpty())
                   ? request.getAttribute("parentName").toString()
                   : (session.getAttribute("parentName") != null ? session.getAttribute("parentName").toString() : Lang.t(request, "Parent", "Ibu Bapa"));
    String tName = (request.getAttribute("teacherName") != null && !request.getAttribute("teacherName").toString().isEmpty())
                   ? request.getAttribute("teacherName").toString()
                   : (session.getAttribute("teacherName") != null ? session.getAttribute("teacherName").toString() : Lang.t(request, "Teacher", "Guru"));

    boolean hasPartner = isTeacherView ? activeParentID > 0 : activeTeacherID > 0;
    String activeChatPartner = isTeacherView ? pName : tName;
    String activePartnerBadge = isTeacherView ? Lang.t(request, "Parent / Guardian", "Ibu Bapa / Penjaga") : Lang.t(request, "Teacher", "Guru");
%>

<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= Lang.t(request, "Parent &amp; Teacher Hub", "Hab Ibu Bapa &amp; Guru") %> - Keedflix Centre</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/chat.css?v=3">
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
            <div class="nb-hub-card">

                <!-- SEPANDUK ATAS KUNING -->
                <div class="hub-top-banner">
                    <div style="display: flex; align-items: center; gap: 14px;">
                        <div class="hub-icon-box">
                            <%= IconUtil.icon("MessageCircle", "icon-md") %>
                        </div>
                        <div>
                            <h2 style="font-size: 1.25rem; font-weight: 900; letter-spacing: -0.3px;"><%= Lang.t(request, "Parent &amp; Teacher Hub", "Hab Ibu Bapa &amp; Guru") %></h2>
                            <p style="font-size: 0.78rem; font-weight: 600; color: #334155;">
                                <%= Lang.t(request, "Direct messages between teachers and parents about student learning", "Komunikasi langsung antara guru dan penjaga berkaitan pembelajaran murid") %>
                            </p>
                        </div>
                    </div>

                    <div class="student-context-pill">
                        <span style="background: #FEF3C7; padding: 4px 6px; border-radius: 8px; border: 1.5px solid #F59E0B; display: inline-flex; align-items: center; color: #D97706;">
                            <%= IconUtil.icon("GraduationCap", "icon-sm") %>
                        </span>
                        <span><%= Lang.t(request, "Student:", "Murid:") %> ${not empty studentName ? studentName : '-'}</span>
                        <span style="color: #94A3B8;">·</span>
                        <span style="color: #64748B; font-weight: 700;">${not empty studentClass ? studentClass : '-'}</span>
                    </div>
                </div>

                <div class="chat-workspace">

                    <!-- BAR SISI SENARAI KENALAN KIRI -->
                    <div class="chat-sidebar">
                        <div class="search-box-wrap">
                            <span class="search-icon"><%= IconUtil.icon("Search", "icon-sm") %></span>
                            <input type="text" class="search-input" id="chatSearchInput" placeholder="<%= Lang.t(request, "Search conversations...", "Cari perbualan...") %>" oninput="filterContacts()">
                        </div>

                        <button type="button" class="new-chat-btn" id="newChatBtn" onclick="toggleNewChat()" aria-pressed="false">
                            <span id="newChatLabel">+ <%= Lang.t(request, "New chat", "Chat baru") %></span>
                        </button>

                        <div class="security-banner">
                            <span style="color: #0D9488; display: inline-flex; margin-top: 1px;">
                                <%= IconUtil.icon("ShieldCheck", "icon-sm") %>
                            </span>
                            <div>
                                <strong style="color: #0F766E;"><%= Lang.t(request, "End-to-End Security:", "Keselamatan Hujung-ke-Hujung:") %></strong> <%= Lang.t(request, "All data is fully protected and follows the school privacy policy.", "Semua data dilindungi sepenuhnya dan mematuhi dasar privasi sekolah.") %>
                            </div>
                        </div>

                        <div class="contact-list" id="contactList">
                            <%
                                if (contactList != null && !contactList.isEmpty()) {
                                    for (HashMap<String, Object> contact : contactList) {
                                        int cId = (int) contact.get("id");
                                        String cName = (String) contact.get("name");
                                        String cSub = (String) contact.get("subtitle");
                                        Timestamp cTime = (Timestamp) contact.get("lastTime");
                                        boolean hasChat = Boolean.TRUE.equals(contact.get("hasChat"));
                                        boolean isActiveContact = isTeacherView ? (cId == activeParentID) : (cId == activeTeacherID);
                                        String targetUrl = isTeacherView
                                            ? ("ChatServlet?parentID=" + cId + "&teacherID=" + activeTeacherID + "&senderRole=Teacher")
                                            : ("ChatServlet?parentID=" + activeParentID + "&teacherID=" + cId + "&senderRole=Parent");
                            %>
                                        <a href="<%= targetUrl %>" data-has-chat="<%= hasChat %>" style="text-decoration: none; color: inherit;<%= hasChat ? "" : " display: none;" %>">
                                            <div class="contact-item <%= isActiveContact ? "active" : "" %>">
                                                <div style="display: flex; align-items: center; gap: 12px; min-width: 0;">
                                                    <div class="contact-avatar">
                                                        <%= isTeacherView ? IconUtil.icon("Users", "icon-md") : IconUtil.icon("UserCheck", "icon-md") %>
                                                    </div>
                                                    <div style="min-width: 0;">
                                                        <h4 style="font-size: 0.82rem; font-weight: 900; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">
                                                            <%= cName %>
                                                        </h4>
                                                        <p style="font-size: 0.7rem; color: #64748B; font-weight: 700; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">
                                                            <%= cSub %>
                                                        </p>
                                                    </div>
                                                </div>
                                                <% if (cTime != null) { %>
                                                    <span class="contact-time"><%= Lang.chatDateShort(request, cTime) %></span>
                                                <% } %>
                                            </div>
                                        </a>
                            <%
                                    }
                                }
                            %>
                            <p class="contact-empty" id="contactEmpty" style="display: none;"></p>
                        </div>
                    </div>

                    <!-- RUANG PERBUALAN KANAN -->
                    <div class="chat-main">
                        <% if (!hasPartner) { %>
                        <div class="chat-none">
                            <div class="hub-icon-box"><%= IconUtil.icon("MessageCircle", "icon-md") %></div>
                            <h3><%= Lang.t(request, "No chat open", "Tiada chat dibuka") %></h3>
                            <p><%= Lang.t(request, "Press New chat on the left to start a conversation.", "Tekan Chat baru di sebelah kiri untuk mula berbual.") %></p>
                        </div>
                        <% } else { %>

                        <!-- Pengepala Perbualan Aktif -->
                        <div class="chat-header">
                            <div style="display: flex; align-items: center; gap: 12px;">
                                <div style="width: 38px; height: 38px; background: var(--yellow-accent); border: 2px solid var(--border-dark); border-radius: 12px; display: flex; align-items: center; justify-content: center;">
                                    <%= isTeacherView ? IconUtil.icon("Users", "icon-md") : IconUtil.icon("UserCheck", "icon-md") %>
                                </div>
                                <div>
                                    <h4 style="font-size: 0.92rem; font-weight: 900;">
                                        <%= activeChatPartner %> (<%= activePartnerBadge %>)
                                    </h4>
                                    <div style="font-size: 0.72rem; color: #10B981; font-weight: 800; display: flex; align-items: center; gap: 5px;">
                                        <span style="width: 7px; height: 7px; background: #10B981; border-radius: 50%; display: inline-block;"></span>
                                        <%= Lang.t(request, "Online", "Dalam Talian") %>
                                    </div>
                                </div>
                            </div>

                            <div class="header-tools">
                                <span title="Audio"><%= IconUtil.icon("Volume2", "icon-sm") %></span>
                                <span style="color: #CBD5E1;">|</span>
                                <span title="<%= Lang.t(request, "Voice call", "Panggilan Suara") %>"><%= IconUtil.icon("Phone", "icon-sm") %></span>
                                <span title="<%= Lang.t(request, "Video call", "Panggilan Video") %>"><%= IconUtil.icon("Video", "icon-sm") %></span>
                                <span title="<%= Lang.t(request, "More options", "Pilihan Lain") %>"><%= IconUtil.icon("MoreVertical", "icon-sm") %></span>
                            </div>
                        </div>

                        <!-- Jalur Sub-Pengepala -->
                        <div class="sim-banner">
                            <span style="color: #6D28D9; font-weight: 800; display: inline-flex; align-items: center; gap: 6px;">
                                <%= IconUtil.icon("Sparkles", "icon-xs") %> <%= Lang.t(request, "Chat directly with", "Mesej terus bersama") %> <%= activeChatPartner %>!
                            </span>
                            <span style="color: #64748B; font-weight: 600;">
                                <%= Lang.t(request, "Pick a quick template below to get started!", "Pilih templat pantas di bawah untuk bertanya soalan!") %>
                            </span>
                        </div>

                        <!-- ALIRAN MESEJ -->
                        <div class="msg-stream" id="msgStream">
                            <%
                                SimpleDateFormat timeFmt = new SimpleDateFormat("hh:mm a");

                                if (chatHistory != null && !chatHistory.isEmpty()) {
                                    String lastDay = null;
                                    for (Chat chat : chatHistory) {
                                        // Mesej dikumpulkan mengikut hari, macam WhatsApp
                                        String day = (chat.getSentDateTime() != null) ? Lang.chatDate(request, chat.getSentDateTime()) : lastDay;
                                        if (lastDay == null || !lastDay.equals(day)) {
                                            if (lastDay != null) { %>
                                                </div>
                                         <% } %>
                                            <div class="msg-day">
                                         <% if (day != null) { %>
                                                <div class="msg-date"><span><%= day %></span></div>
                                         <% }
                                            lastDay = (day != null) ? day : "";
                                        }
                                        String msgRole = (chat.getSenderRole() != null) ? chat.getSenderRole() : "Parent";
                                        boolean isOwn = msgRole.equalsIgnoreCase(currentRole);
                                        String displaySender = "parent".equalsIgnoreCase(msgRole) ? pName : (tName + " (" + Lang.t(request, "Teacher", "Guru") + ")");
                                        String formattedTime = (chat.getSentDateTime() != null) ? timeFmt.format(chat.getSentDateTime()) : "";
                            %>
                                        <div class="msg-group <%= isOwn ? "own" : "other" %>">
                                            <div class="msg-sender-label"><%= displaySender %></div>
                                            <div class="msg-bubble <%= isOwn ? "msg-own" : "msg-other" %>">
                                                <div><%= chat.getMessageContent() %></div>
                                                <div class="msg-meta">
                                                    <span><%= formattedTime %></span>
                                                    <% if (isOwn) { %>
                                                        <span title="<%= chat.isRead() ? Lang.t(request, "Read", "Dibaca") : Lang.t(request, "Sent", "Dihantar") %>" style="display: inline-flex; align-items: center;">
                                                            <i data-lucide="check-check" class="icon-xs <%= chat.isRead() ? "icon-read-blue" : "icon-sent-gray" %>"></i>
                                                        </span>
                                                    <% } %>
                                                </div>
                                            </div>
                                        </div>
                            <%
                                    }
                            %>
                                    </div>
                            <%
                                } else {
                            %>
                                    <div style="text-align: center; color: #94A3B8; font-size: 0.8rem; font-weight: 700; margin-top: 40px;">
                                        <%= Lang.t(request, "No messages yet. Start the conversation below!", "Tiada rekod perbualan lagi. Mulakan mesej anda di bawah!") %>
                                    </div>
                            <%
                                }
                            %>
                        </div>

                        <!-- TEMPLAT MESEJ PANTAS -->
                        <div class="quick-templates-bar">
                            <% if (isTeacherView) { %>
                                <button type="button" class="template-pill" onclick="setQuickMsg('<%= Lang.t(request, "Hello, your child showed very good improvement in class today!", "Selamat sejahtera, anak anda menunjukkan peningkatan yang sangat baik dalam kelas hari ini!") %>')">
                                    <%= IconUtil.icon("Star", "icon-xs") %> <%= Lang.t(request, "Share Student Achievement", "Kongsi Pencapaian Murid") %>
                                </button>
                                <button type="button" class="template-pill" onclick="setQuickMsg('<%= Lang.t(request, "Please check Learning Progress for the latest weekly assessment report.", "Sila semak modul Kemajuan Pembelajaran untuk laporan pentaksiran mingguan terkini.") %>')">
                                    <%= IconUtil.icon("BarChart3", "icon-xs") %> <%= Lang.t(request, "Weekly Report Notice", "Maklum Laporan Mingguan") %>
                                </button>
                                <button type="button" class="template-pill" onclick="setQuickMsg('<%= Lang.t(request, "Thank you for helping your child practise at home.", "Terima kasih atas kerjasama pihak ibu bapa dalam memantau latihan di rumah.") %>')">
                                    <%= IconUtil.icon("HeartHandshake", "icon-xs") %> <%= Lang.t(request, "Thank Parents", "Penghargaan Penjaga") %>
                                </button>
                            <% } else { %>
                                <button type="button" class="template-pill" onclick="setQuickMsg('<%= Lang.t(request, "About Maths: How is my child doing in counting activities this week?", "Tanya perkembangan Matematik: Bagaimanakah prestasi anak saya dalam aktiviti mengira minggu ini?") %>')">
                                    <%= IconUtil.icon("BarChart3", "icon-xs") %> <%= Lang.t(request, "Ask about Maths progress", "Tanya perkembangan Matematik") %>
                                </button>
                                <button type="button" class="template-pill" onclick="setQuickMsg('<%= Lang.t(request, "About pencil grip: Has the tripod grip improved when writing?", "Tanya cara pegang pensel: Adakah terdapat peningkatan pada cara pegangan tripod semasa menulis?") %>')">
                                    <%= IconUtil.icon("PenTool", "icon-xs") %> <%= Lang.t(request, "Ask about pencil grip", "Tanya cara pegang pensel") %>
                                </button>
                                <button type="button" class="template-pill" onclick="setQuickMsg('<%= Lang.t(request, "Thank you, teacher, for the detailed feedback and guidance!", "Terima kasih cikgu atas maklum balas dan bimbingan yang terperinci!") %>')">
                                    <%= IconUtil.icon("Heart", "icon-xs") %> <%= Lang.t(request, "Say Thank You", "Hantar Penghargaan") %>
                                </button>
                            <% } %>
                        </div>

                        <!-- BORANG INPUT BAWAH -->
                        <form action="${pageContext.request.contextPath}/ChatServlet" method="POST" class="chat-input-form">
                            <input type="hidden" name="parentID" value="<%= activeParentID %>">
                            <input type="hidden" name="teacherID" value="<%= activeTeacherID %>">
                            <input type="hidden" name="senderRole" value="<%= isTeacherView ? "Teacher" : "Parent" %>">

                            <div class="input-action-icons">
                                <span title="Emoji"><%= IconUtil.icon("Smile", "icon-md") %></span>
                                <span title="<%= Lang.t(request, "Attach file", "Lampirkan Fail") %>"><%= IconUtil.icon("Paperclip", "icon-md") %></span>
                            </div>

                            <input type="text" name="messageContent" id="messageInput" class="chat-text-input" 
                                   placeholder="<%= Lang.t(request, "Type a message...", "Taip mesej...") %>" required autocomplete="off">
                            
                            <button type="submit" class="send-icon-btn" title="<%= Lang.t(request, "Send message", "Hantar Mesej") %>">
                                <%= IconUtil.icon("Send", "icon-md") %>
                            </button>
                        </form>
                        <% } %>

                    </div>
                </div>

            </div>
        </div>
    </main>
</div>

<script>
    function setQuickMsg(text) {
        const input = document.getElementById('messageInput');
        input.value = text;
        input.focus();
    }

    // Biasa: hanya kenalan yang sudah ada chat. "Chat baru": hanya yang belum. Carian: semua.
    let choosingNew = false;

    function toggleNewChat() {
        choosingNew = !choosingNew;
        document.getElementById('chatSearchInput').value = '';
        document.getElementById('newChatBtn').setAttribute('aria-pressed', choosingNew);
        document.getElementById('newChatLabel').textContent = choosingNew
            ? "\u2190 <%= Lang.t(request, "Back to chats", "Kembali ke chat") %>"
            : "+ <%= Lang.t(request, "New chat", "Chat baru") %>";
        filterContacts();
    }

    function filterContacts() {
        const query = document.getElementById('chatSearchInput').value.trim().toLowerCase();
        let shown = 0;
        document.querySelectorAll('#contactList a').forEach(item => {
            const hasChat = item.dataset.hasChat === 'true';
            const show = query ? item.textContent.toLowerCase().includes(query) : hasChat !== choosingNew;
            item.style.display = show ? 'block' : 'none';
            if (show) shown++;
        });

        const empty = document.getElementById('contactEmpty');
        empty.style.display = shown ? 'none' : 'block';
        empty.textContent = query
            ? "<%= Lang.t(request, "No matching name.", "Tiada nama yang sepadan.") %>"
            : choosingNew
                ? "<%= Lang.t(request, "You already have a chat with everyone.", "Anda sudah ada chat dengan semua orang.") %>"
                : "<%= Lang.t(request, "No chats yet. Press New chat to start.", "Belum ada chat. Tekan Chat baru untuk mula.") %>";
    }
    filterContacts();

    window.onload = function() {
        var stream = document.getElementById('msgStream');
        if (stream) stream.scrollTop = stream.scrollHeight;
    };
</script>

<jsp:include page="icons.jsp" />
</body>
</html>