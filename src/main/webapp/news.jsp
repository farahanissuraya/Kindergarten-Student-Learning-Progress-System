<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="util.Lang"%>
<%@ page import="java.util.List"%>
<%@ page import="java.text.SimpleDateFormat"%>
<%@ page import="bean.News"%>
<%@ page import="dao.NewsDAO"%>
<%@ page import="util.IconUtil"%>
<%
    List<News> newsList = (List<News>) request.getAttribute("newsList");
    
    NewsDAO newsDAOForName = new NewsDAO();
    SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd");
    
    String userRole = (String) session.getAttribute("userRole");
    if (userRole == null || userRole.isBlank()) {
        userRole = (String) session.getAttribute("role");
    }
    if (userRole == null || userRole.isBlank()) {
        userRole = "Teacher";
    }

    String roleLabel = Lang.role(request, userRole);

    boolean canCreate = "Teacher".equalsIgnoreCase(userRole);
    boolean canUpdate = "Teacher".equalsIgnoreCase(userRole);
    boolean canDelete = "Admin".equalsIgnoreCase(userRole);
    
    String selectedCategory = request.getParameter("category");
    if (selectedCategory == null) selectedCategory = "All";
    
    String viewMode = request.getParameter("mode");
    boolean isEditorMode = "create".equals(viewMode) || "edit".equals(viewMode);
    
    News editNews = null;
    if ("edit".equals(viewMode) && request.getParameter("id") != null) {
        try {
            int editId = Integer.parseInt(request.getParameter("id"));
            if (newsList != null) {
                for (News n : newsList) {
                    if (n.getNewsID() == editId) {
                        editNews = n;
                        break;
                    }
                }
            }
            if (editNews == null) {
                editNews = newsDAOForName.getNewsById(editId);
            }
        } catch (Exception e) {}
    }

    String editExistingAtt = (editNews != null && editNews.getNewsAttachment() != null)
            ? editNews.getNewsAttachment().trim() : "";

    String initialCatRaw = (editNews != null && editNews.getNewsCategory() != null) ? editNews.getNewsCategory() : "Academic Focus";
    String initialCatLabel = Lang.newsCategory(request, initialCatRaw);
%>
<!DOCTYPE html>
<html lang="<%= Lang.get(request) %>">
<head>
    <meta charset="UTF-8">
    <title>Keedflix Centre - <%= Lang.t(request, "News &amp; Bulletins", "Berita &amp; Buletin") %></title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/news.css?v=7">
</head>
<body>

    <div class="app-layout">
        <aside class="app-sidebar-wrapper">
            <% request.setAttribute("activeTab", "news"); %>
            <jsp:include page="sidebar.jsp" />
        </aside>

        <main class="app-main-wrapper">
            <div class="app-header-wrapper">
                <jsp:include page="header.jsp" />
            </div>

            <div class="app-content-body">
                <div class="container">
                    
                    <% if (isEditorMode) { %>
                        <!-- ================= PENYUNTING HALAMAN PENUH ================= -->
                        
                        <!-- 1. Bar Pengepala -->
                        <div class="neo-card" style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 16px; padding: 20px 28px;">
                            <div style="display: flex; align-items: center; gap: 16px; flex-wrap: wrap;">
                                <a href="NewsServlet" class="btn-neo" style="background: #FFF; border-radius: 16px;">
                                    <%= IconUtil.icon("ArrowLeft", "icon-sm") %>
                                    <span><%= Lang.t(request, "Back to Bulletins", "Kembali ke Buletin") %></span>
                                </a>
                                <div style="height: 24px; width: 2px; background: #CBD5E1;"></div>
                                <div>
                                    <div style="display: flex; gap: 8px; margin-bottom: 4px;">
                                        <span class="badge badge-academic"><%= Lang.t(request, "Keedflix Bulletin", "Buletin Keedflix") %></span>
                                        <span id="previewCatBadge" class="badge badge-academic"><%= initialCatLabel %></span>
                                    </div>
                                    <h1 style="font-size: 1.5rem; font-weight: 900; margin: 0;"><%= (editNews != null) ? Lang.t(request, "Update Weekly Bulletin", "Kemaskini Buletin Mingguan") : Lang.t(request, "Create New Weekly Bulletin", "Cipta Buletin Mingguan Baharu") %></h1>
                                </div>
                            </div>
                            <div style="font-size: 0.85rem; font-weight: 800; color: #64748B;">
                                <%= Lang.t(request, "Publisher:", "Penerbit:") %> <span style="color: #2D3436;"><%= Lang.t(request, "Your Role", "Peranan Anda") %></span> (<%= roleLabel %>)
                            </div>
                        </div>

                        <!-- 2. Kad Pratonton Langsung -->
                        <div class="neo-card" style="background: #FFFDF7;">
                            <div style="display: flex; justify-content: space-between; align-items: center; border-bottom: 2px solid #E2E8F0; padding-bottom: 12px; margin-bottom: 20px;">
                                <div style="display: flex; align-items: center; gap: 10px;">
                                    <div style="width: 32px; height: 32px; background: #FFD02C; border: 2px solid #2D3436; border-radius: 10px; display: flex; align-items: center; justify-content: center;">
                                        <%= IconUtil.icon("Eye", "icon-sm") %>
                                    </div>
                                    <div>
                                        <h3 style="font-size: 1rem; font-weight: 900; margin: 0;"><%= Lang.t(request, "Bulletin Card Preview", "Pratonton Kad Buletin") %></h3>
                                        <p style="font-size: 0.75rem; color: #64748B; margin: 0;"><%= Lang.t(request, "This is how the news card will look to parents and teachers.", "Paparan sebenar bagaimana kad berita ini akan kelihatan kepada ibu bapa dan guru.") %></p>
                                    </div>
                                </div>
                                <span class="badge" style="background: #FFF; border-color: #2D3436;"><%= Lang.t(request, "News Card Preview", "Pratonton Kad Berita") %></span>
                            </div>

                            <div style="max-width: 700px; margin: 0 auto; background: #FFF; border: 2.5px solid #2D3436; border-radius: 20px; padding: 24px; box-shadow: 4px 4px 0px 0px #2D3436;">
                                <div style="display: flex; gap: 8px; margin-bottom: 12px; align-items: center; flex-wrap: wrap;">
                                    <span id="cardPrevCat" class="badge badge-academic"><%= initialCatLabel %></span>
                                    <span id="cardPrevAud" class="badge-aud"><%= Lang.t(request, "Audience: All", "Sasaran: Semua") %></span>
                                    <span id="cardPrevAttBadge" class="badge" style="background: #F3E8FF; color: #7E22CE; border-color: #C084FC; display: none;">0 <%= Lang.t(request, "Attachments", "Lampiran") %></span>
                                </div>
                                <h3 id="cardPrevTitle" style="font-size: 1.2rem; font-weight: 900; margin: 0 0 10px 0; color: #2D3436;"><%= Lang.t(request, "Your bulletin title will appear here...", "Tajuk Buletin Mingguan Akan Dipaparkan Di Sini...") %></h3>
                                <p id="cardPrevContent" style="font-size: 0.85rem; font-weight: 600; color: #4B5563; line-height: 1.5; margin: 0 0 16px 0; white-space: pre-line;"><%= Lang.t(request, "Weekly news, curriculum announcements, learning activities and friendly messages for families will appear here as you type...", "Kandungan berita mingguan, pengumuman kurikulum, makluman aktiviti pembelajaran, dan pesanan mesra untuk keluarga akan dipaparkan di bahagian ini secara langsung semasa anda menaip...") %></p>
                                
                                <!-- Pratonton Cip Lampiran Langsung -->
                                <div id="cardPrevAttList" style="display: none; flex-wrap: wrap; gap: 8px; margin-bottom: 16px;"></div>

                                <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1.5px solid #E2E8F0; padding-top: 12px; font-size: 0.78rem; font-weight: 700; color: #64748B;">
                                    <span class="meta-item"><%= IconUtil.icon("User", "icon-xs") %> <%= Lang.t(request, "Keedflix Educator", "Pendidik Keedflix") %> (<%= roleLabel %>)</span>
                                    <span class="meta-item"><%= IconUtil.icon("Calendar", "icon-xs") %> <%= sdf.format(new java.util.Date()) %></span>
                                </div>
                            </div>
                        </div>

                        <!-- 3. Bahagian Borang -->
                        <form action="NewsServlet" method="POST" enctype="multipart/form-data">
                            <input type="hidden" name="action" value="<%= (editNews != null) ? "update" : "add" %>">
                            <% if (editNews != null) { %>
                                <input type="hidden" name="newsID" value="<%= editNews.getNewsID() %>">
                            <% } %>
                            <input type="hidden" id="existingAttachmentsInput" name="existingAttachments" value="<%= editExistingAtt %>">

                            <!-- Bahagian 1: Butiran Asas -->
                            <div class="neo-card">
                                <div style="display: flex; align-items: center; gap: 10px; border-bottom: 2px solid #E2E8F0; padding-bottom: 12px; margin-bottom: 20px;">
                                    <div style="width: 32px; height: 32px; background: #FFD02C; border: 2px solid #2D3436; border-radius: 10px; display: flex; align-items: center; justify-content: center;">
                                        <%= IconUtil.icon("Newspaper", "icon-sm") %>
                                    </div>
                                    <div>
                                        <h3 style="font-size: 1.1rem; font-weight: 900; margin: 0;"><%= Lang.t(request, "1. Basic Details &amp; Bulletin Title", "1. Butiran Asas &amp; Tajuk Utama Buletin") %></h3>
                                        <p style="font-size: 0.75rem; color: #64748B; margin: 0;"><%= Lang.t(request, "Write a clear title, then choose the category and audience.", "Tetapkan tajuk berita yang menarik, pilih kategori teras, dan sasaran pembaca.") %></p>
                                    </div>
                                </div>

                                <div class="form-group">
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;">
                                        <label style="margin: 0;"><%= Lang.t(request, "Bulletin / Article Title *", "Tajuk Buletin / Artikel *") %></label>
                                        <span style="font-size: 0.75rem; color: #64748B; font-weight: 700;"><%= Lang.t(request, "Choose a quick topic or type your own:", "Pilih cadangan topik pantas atau taip sendiri:") %></span>
                                    </div>
                                    <input type="text" id="inputTitle" name="title" value="<%= (editNews != null) ? editNews.getNewsTitle() : "" %>" placeholder="<%= Lang.t(request, "Example: Phonics Discovery & Rhyming Syllables Week", "Contoh: Minggu Penerokaan Fonik & Bacaan Suku Kata Berirama") %>" required oninput="updatePreview()">
                                    
                                    <!-- Cip Topik Pantas -->
                                    <div style="display: flex; gap: 8px; flex-wrap: wrap; margin-top: 12px;">
                                        <span style="font-size: 11px; font-weight: 900; color: #64748B; align-self: center;"><%= Lang.t(request, "Quick Topics:", "Cadangan Topik Pantas:") %></span>
                                        <button type="button" class="topic-chip" onclick="applyTopic('<%= Lang.t(request, "Phonics Discovery & Rhyming CVC Words Week", "Minggu Penerokaan Fonik & Bacaan CVC Berirama") %>', 'Academic Focus', '<%= Lang.t(request, "This week, our preschool students will practise vowel and consonant sounds and blend simple CVC words.", "Sepanjang minggu ini, murid-murid prasekolah akan mendalami kemahiran membunyikan vokal dan konsonan serta penggabungan perkataan mudah CVC.") %>')"><%= Lang.t(request, "Phonics Discovery &amp; Rhyming CVC Words Week", "Minggu Penerokaan Fonik &amp; Bacaan CVC Berirama") %></button>
                                        <button type="button" class="topic-chip" onclick="applyTopic('<%= Lang.t(request, "Counting Carnival & Little Mathematicians Day", "Karnival Mengira Musim Luruh & Hari Matematik Cilik") %>', 'Event', '<%= Lang.t(request, "All parents are warmly invited to join our Little Mathematicians Day this Friday.", "Jemputan mesra kepada semua ibu bapa untuk menyertai Hari Matematik Cilik pada hari Jumaat ini.") %>')"><%= Lang.t(request, "Counting Carnival &amp; Little Mathematicians Day", "Karnival Mengira Musim Luruh &amp; Hari Matematik Cilik") %></button>
                                        <button type="button" class="topic-chip" onclick="applyTopic('<%= Lang.t(request, "School Term Holiday Notice & Home Module", "Makluman Cuti Penggal Persekolahan & Modul Rumah") %>', 'Holiday', '<%= Lang.t(request, "The centre will be closed for the school term holiday starting next week.", "Pusat pembelajaran akan bercuti sempena cuti penggal persekolahan mulai minggu hadapan.") %>')"><%= Lang.t(request, "School Term Holiday Notice", "Makluman Cuti Penggal Persekolahan") %></button>
                                    </div>
                                </div>

                                <!-- Grid Pemilihan Kategori -->
                                <div class="form-group">
                                    <label><%= Lang.t(request, "Choose Bulletin Category", "Pilih Kategori Buletin") %></label>
                                    <input type="hidden" id="selectedCategoryInput" name="category" value="<%= (editNews != null) ? editNews.getNewsCategory() : "Academic Focus" %>">
                                    <div style="display: grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap: 12px; margin-top: 8px;">
                                        <% String currentCat = editNews != null ? editNews.getNewsCategory() : "Academic Focus"; %>
                                        <div class="cat-select-card <%= "Alert".equalsIgnoreCase(currentCat) ? "selected" : "" %>" data-cat-value="Alert" onclick="setCategory('Alert', '<%= Lang.newsCategory(request, "Alert") %>', this)">
                                            <%= IconUtil.icon("AlertTriangle", "icon-md") %>
                                            <span style="font-size: 0.8rem;"><%= Lang.newsCategory(request, "Alert") %></span>
                                        </div>
                                        <div class="cat-select-card <%= "Academic Focus".equalsIgnoreCase(currentCat) ? "selected" : "" %>" data-cat-value="Academic Focus" onclick="setCategory('Academic Focus', '<%= Lang.newsCategory(request, "Academic Focus") %>', this)">
                                            <%= IconUtil.icon("BookOpen", "icon-md") %>
                                            <span style="font-size: 0.8rem;"><%= Lang.newsCategory(request, "Academic Focus") %></span>
                                        </div>
                                        <div class="cat-select-card <%= "Announcement".equalsIgnoreCase(currentCat) ? "selected" : "" %>" data-cat-value="Announcement" onclick="setCategory('Announcement', '<%= Lang.newsCategory(request, "Announcement") %>', this)">
                                            <%= IconUtil.icon("Bell", "icon-md") %>
                                            <span style="font-size: 0.8rem;"><%= Lang.newsCategory(request, "Announcement") %></span>
                                        </div>
                                        <div class="cat-select-card <%= "Event".equalsIgnoreCase(currentCat) ? "selected" : "" %>" data-cat-value="Event" onclick="setCategory('Event', '<%= Lang.newsCategory(request, "Event") %>', this)">
                                            <%= IconUtil.icon("PartyPopper", "icon-md") %>
                                            <span style="font-size: 0.8rem;"><%= Lang.newsCategory(request, "Event") %></span>
                                        </div>
                                        <div class="cat-select-card <%= "Holiday".equalsIgnoreCase(currentCat) ? "selected" : "" %>" data-cat-value="Holiday" onclick="setCategory('Holiday', '<%= Lang.newsCategory(request, "Holiday") %>', this)">
                                            <%= IconUtil.icon("Palmtree", "icon-md") %>
                                            <span style="font-size: 0.8rem;"><%= Lang.newsCategory(request, "Holiday") %></span>
                                        </div>
                                    </div>
                                </div>

                                <!-- Grid Sasaran Pembaca -->
                                <div class="form-group" style="margin-bottom: 0;">
                                    <label><%= Lang.t(request, "Audience", "Sasaran Pembaca") %></label>
                                    <input type="hidden" id="selectedAudienceInput" name="targetAudience" value="<%= (editNews != null) ? editNews.getTargetAudience() : "All" %>">
                                    <div style="display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 12px; margin-top: 8px;">
                                        <% String currentAud = editNews != null ? editNews.getTargetAudience() : "All"; %>
                                        <div class="audience-card <%= "All".equals(currentAud) ? "selected" : "" %>" onclick="setAudience('All', this)">
                                            <div style="font-weight: 900; font-size: 0.9rem;"><%= Lang.t(request, "Whole Community", "Semua Komuniti") %></div>
                                            <div style="font-size: 0.75rem; color: #64748B;"><%= Lang.t(request, "Parents &amp; Teachers", "Ibu Bapa &amp; Guru") %></div>
                                        </div>
                                        <div class="audience-card <%= "Parents".equals(currentAud) ? "selected" : "" %>" onclick="setAudience('Parents', this)">
                                            <div style="font-weight: 900; font-size: 0.9rem;"><%= Lang.t(request, "Parents Only", "Ibu Bapa Sahaja") %></div>
                                            <div style="font-size: 0.75rem; color: #64748B;"><%= Lang.t(request, "Student Families", "Keluarga Murid") %></div>
                                        </div>
                                        <div class="audience-card <%= "Teachers".equals(currentAud) ? "selected" : "" %>" onclick="setAudience('Teachers', this)">
                                            <div style="font-weight: 900; font-size: 0.9rem;"><%= Lang.t(request, "Teachers &amp; Staff Only", "Guru &amp; Staf Sahaja") %></div>
                                            <div style="font-size: 0.75rem; color: #64748B;"><%= Lang.t(request, "Educators", "Warga Pendidik") %></div>
                                        </div>
                                    </div>
                                </div>
                            </div>

                            <!-- Bahagian 2: Kandungan Mesej & Lampiran -->
                            <div class="neo-card" style="margin-top: 24px;">
                                <div style="display: flex; align-items: center; gap: 10px; border-bottom: 2px solid #E2E8F0; padding-bottom: 12px; margin-bottom: 20px;">
                                    <div style="width: 32px; height: 32px; background: #7BE495; border: 2px solid #2D3436; border-radius: 10px; display: flex; align-items: center; justify-content: center;">
                                        <%= IconUtil.icon("Edit3", "icon-sm") %>
                                    </div>
                                    <div>
                                        <h3 style="font-size: 1.1rem; font-weight: 900; margin: 0;"><%= Lang.t(request, "2. Bulletin Message &amp; Pin Setting", "2. Kandungan Mesej Buletin &amp; Tetapan Penonjolan") %></h3>
                                        <p style="font-size: 0.75rem; color: #64748B; margin: 0;"><%= Lang.t(request, "Clearly describe the activity, learning goals or important instructions.", "Tulis penerangan aktiviti, objektif pembelajaran, atau arahan penting secara jelas.") %></p>
                                    </div>
                                </div>

                                <div class="form-group">
                                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;">
                                        <label style="margin: 0;"><%= Lang.t(request, "Bulletin Text", "Teks Kandungan Buletin") %></label>
                                        <span id="charCount" style="font-size: 0.75rem; color: #64748B; font-family: monospace; font-weight: 800;">0 <%= Lang.t(request, "characters", "aksara") %></span>
                                    </div>
                                    <textarea id="inputContent" name="content" rows="6" placeholder="<%= Lang.t(request, "Describe the weekly activities, learning goals, important dates or practical tips for parents...", "Terangkan secara terperinci mengenai aktiviti mingguan, objektif pembelajaran, tarikh penting, atau pesanan praktikal untuk ibu bapa...") %>" required oninput="updatePreview()"><%= (editNews != null) ? editNews.getNewsContent() : "" %></textarea>
                                </div>

                                <!-- Lampiran Gambar & Dokumen -->
                                <div class="att-box-wrapper">
                                    <div class="att-centered-content">
                                        <div class="att-icon-square">
                                            <%= IconUtil.icon("Image", "icon-md") %>
                                        </div>
                                        <div class="att-title"><%= Lang.t(request, "Image &amp; Document Attachments", "Lampiran Gambar &amp; Dokumen") %></div>
                                        <div class="att-sub"><%= Lang.t(request, "Upload activity photos or reference files (PDF/Document). Maximum 5 attachments (5MB limit per file).", "Muat naik gambar aktiviti atau fail rujukan (PDF/Dokumen). Maksimum 5 lampiran (Had 5MB setiap fail).") %></div>

                                        <label for="newsAttachmentInput" class="att-upload-btn" style="margin-top: 14px;">
                                            <%= IconUtil.icon("Upload", "icon-xs") %>
                                            <span><%= Lang.t(request, "Add Image / File", "Tambah Gambar / Fail") %></span>
                                        </label>
                                        <input type="file" id="newsAttachmentInput" name="newsAttachment"
                                               accept="image/*,.pdf,.doc,.docx,.ppt,.pptx" multiple style="display: none;">
                                    </div>

                                    <!-- Mesej Amaran Saiz / Had Fail -->
                                    <div id="attErrorBanner" class="att-error-banner" style="display: none;"></div>

                                    <!-- Pratonton Kad Lampiran Sedia Ada + Baharu -->
                                    <div id="attPreviewGrid" class="att-preview-grid" style="display: none;"></div>
                                </div>

                                <!-- Kotak Semat Pengumuman -->
                                <div style="border: 2.5px solid #2D3436; border-radius: 16px; padding: 16px; background: #FEFCE8; display: flex; align-items: center; justify-content: space-between; cursor: pointer;" onclick="togglePin()">
                                    <div style="display: flex; align-items: center; gap: 12px;">
                                        <div style="width: 36px; height: 36px; background: #FFD02C; border: 2px solid #2D3436; border-radius: 10px; display: flex; align-items: center; justify-content: center;">
                                            <%= IconUtil.icon("Pin", "icon-md") %>
                                        </div>
                                        <div>
                                            <div style="font-weight: 900; font-size: 0.9rem;"><%= Lang.t(request, "Pin as Main Announcement", "Sematkan Sebagai Pengumuman Utama") %></div>
                                            <div style="font-size: 0.75rem; color: #64748B;"><%= Lang.t(request, "A pinned bulletin always stays at the top of the feed with a highlighted frame.", "Buletin yang disematkan akan sentiasa berada di kedudukan paling atas suapan dengan bingkai serlahan khas.") %></div>
                                        </div>
                                    </div>
                                    <input type="checkbox" id="inputPinned" name="pinned" style="width: 22px; height: 22px; cursor: pointer;" <%= (editNews != null && editNews.isPinned()) ? "checked" : "" %> onclick="event.stopPropagation();">
                                </div>
                            </div>

                            <!-- Bahagian 3: Bar Tindakan Hantar -->
                            <div class="neo-card" style="margin-top: 24px; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 16px; padding: 20px 28px;">
                                <div style="font-size: 0.8rem; font-weight: 700; color: #64748B; display: inline-flex; align-items: center; gap: 8px;">
                                    <%= IconUtil.icon("Info", "icon-sm") %>
                                    <span><%= Lang.t(request, "A published bulletin appears for parents and teachers right away.", "Buletin yang diterbitkan akan terus diselaraskan ke papan pemuka ibu bapa dan guru secara masa nyata.") %></span>
                                </div>
                                <div style="display: flex; gap: 12px; justify-content: flex-end;">
                                    <a href="NewsServlet" class="btn-neo" style="background: #FFF;"><%= Lang.t(request, "Cancel", "Batal") %></a>
                                    <button type="submit" class="btn-neo btn-yellow" style="padding: 12px 28px; font-size: 0.95rem;">
                                        <%= IconUtil.icon("Send", "icon-sm") %>
                                        <span><%= (editNews != null) ? Lang.t(request, "Save Changes", "Simpan Kemaskini") : Lang.t(request, "Publish Weekly Bulletin", "Terbitkan Buletin Mingguan") %></span>
                                    </button>
                                </div>
                            </div>
                        </form>

                        <script>
                            const CONTEXT_PATH = '<%= request.getContextPath() %>';
                            const MAX_ATT_FILES = 5;
                            const MAX_ATT_BYTES = 5 * 1024 * 1024; // 5MB
                            let existingPaths = [];
                            let newSelectedFiles = [];

                            const AUDIENCE_LABELS = {
                                'All': '<%= Lang.t(request, "All", "Semua") %>',
                                'Parents': '<%= Lang.t(request, "Parents", "Ibu Bapa") %>',
                                'Teachers': '<%= Lang.t(request, "Teachers & Staff", "Guru & Staf") %>'
                            };

                            (function initAttachments() {
                                const rawExisting = document.getElementById('existingAttachmentsInput').value;
                                if (rawExisting && rawExisting.trim() !== '') {
                                    existingPaths = rawExisting.split(',').map(s => s.trim()).filter(Boolean);
                                }

                                const fileInput = document.getElementById('newsAttachmentInput');
                                fileInput.addEventListener('change', function (e) {
                                    clearAttError();
                                    const incoming = Array.from(e.target.files || []);
                                    for (const file of incoming) {
                                        if ((existingPaths.length + newSelectedFiles.length) >= MAX_ATT_FILES) {
                                            showAttError('<%= Lang.t(request, "Maximum", "Maksimum") %> ' + MAX_ATT_FILES + ' <%= Lang.t(request, "attachments allowed.", "lampiran sahaja dibenarkan.") %>');
                                            break;
                                        }
                                        if (file.size > MAX_ATT_BYTES) {
                                            showAttError('<%= Lang.t(request, "File", "Fail") %> "' + file.name + '" <%= Lang.t(request, "is over the 5MB attachment limit.", "melebihi had 5MB untuk lampiran dokumen.") %>');
                                            continue;
                                        }
                                        newSelectedFiles.push(file);
                                    }
                                    syncFileInput();
                                    renderAttachmentPreviews();
                                });
                            })();

                            function showAttError(msg) {
                                const banner = document.getElementById('attErrorBanner');
                                banner.textContent = '⚠ ' + msg;
                                banner.style.display = 'block';
                            }

                            function clearAttError() {
                                const banner = document.getElementById('attErrorBanner');
                                banner.textContent = '';
                                banner.style.display = 'none';
                            }

                            function syncFileInput() {
                                const fileInput = document.getElementById('newsAttachmentInput');
                                const dt = new DataTransfer();
                                newSelectedFiles.forEach(f => dt.items.add(f));
                                fileInput.files = dt.files;
                                document.getElementById('existingAttachmentsInput').value = existingPaths.join(',');
                            }

                            function renderAttachmentPreviews() {
                                const grid = document.getElementById('attPreviewGrid');
                                const liveBadge = document.getElementById('cardPrevAttBadge');
                                const liveList = document.getElementById('cardPrevAttList');
                                grid.innerHTML = '';
                                liveList.innerHTML = '';

                                const totalCount = existingPaths.length + newSelectedFiles.length;
                                if (totalCount === 0) {
                                    grid.style.display = 'none';
                                    liveBadge.style.display = 'none';
                                    liveList.style.display = 'none';
                                    return;
                                }

                                grid.style.display = 'grid';
                                liveBadge.style.display = 'inline-flex';
                                liveBadge.innerText = totalCount + ' <%= Lang.t(request, "Attachments", "Lampiran") %>';
                                liveList.style.display = 'flex';

                                existingPaths.forEach((relPath, idx) => {
                                    const cleanName = relPath.split('/').pop().replace(/^\d+_\d+_/, '');
                                    const isImg = /\.(jpg|jpeg|png|gif|webp)$/i.test(relPath);

                                    const card = document.createElement('div');
                                    card.className = 'att-file-card';

                                    let thumb;
                                    if (isImg) {
                                        thumb = document.createElement('img');
                                        thumb.className = 'att-thumb';
                                        thumb.src = CONTEXT_PATH + '/' + relPath;
                                    } else {
                                        thumb = document.createElement('div');
                                        thumb.className = 'att-thumb';
                                        const ext = cleanName.split('.').pop().toUpperCase();
                                        thumb.textContent = ext.substring(0, 4);
                                    }

                                    const meta = document.createElement('div');
                                    meta.className = 'att-file-meta';
                                    meta.innerHTML = '<div class="att-file-name" title="' + cleanName + '">' + cleanName + '</div>' +
                                                     '<div class="att-file-size"><%= Lang.t(request, "Saved", "Tersimpan") %></div>';

                                    const rmBtn = document.createElement('button');
                                    rmBtn.type = 'button';
                                    rmBtn.className = 'att-remove-btn';
                                    rmBtn.innerHTML = '&times;';
                                    rmBtn.title = '<%= Lang.t(request, "Remove attachment", "Buang lampiran") %>';
                                    rmBtn.onclick = function () {
                                        existingPaths.splice(idx, 1);
                                        syncFileInput();
                                        renderAttachmentPreviews();
                                    };

                                    card.appendChild(thumb);
                                    card.appendChild(meta);
                                    card.appendChild(rmBtn);
                                    grid.appendChild(card);

                                    const chip = document.createElement('span');
                                    chip.className = 'att-live-chip';
                                    chip.textContent = (isImg ? '🖼 ' : '📄 ') + cleanName;
                                    liveList.appendChild(chip);
                                });

                                newSelectedFiles.forEach((file, idx) => {
                                    const isImg = file.type.startsWith('image/');
                                    const card = document.createElement('div');
                                    card.className = 'att-file-card';

                                    let thumb;
                                    if (isImg) {
                                        thumb = document.createElement('img');
                                        thumb.className = 'att-thumb';
                                        thumb.src = URL.createObjectURL(file);
                                    } else {
                                        thumb = document.createElement('div');
                                        thumb.className = 'att-thumb';
                                        const ext = file.name.split('.').pop().toUpperCase();
                                        thumb.textContent = ext.substring(0, 4);
                                    }

                                    const meta = document.createElement('div');
                                    meta.className = 'att-file-meta';
                                    const sizeStr = (file.size / (1024 * 1024)).toFixed(2) + ' MB';
                                    meta.innerHTML = '<div class="att-file-name" title="' + file.name + '">' + file.name + '</div>' +
                                                     '<div class="att-file-size">' + (isImg ? '<%= Lang.t(request, "Image", "Gambar") %>' : '<%= Lang.t(request, "Document", "Dokumen") %>') + ' · ' + sizeStr + '</div>';

                                    const rmBtn = document.createElement('button');
                                    rmBtn.type = 'button';
                                    rmBtn.className = 'att-remove-btn';
                                    rmBtn.innerHTML = '&times;';
                                    rmBtn.title = '<%= Lang.t(request, "Remove attachment", "Buang lampiran") %>';
                                    rmBtn.onclick = function () {
                                        newSelectedFiles.splice(idx, 1);
                                        syncFileInput();
                                        renderAttachmentPreviews();
                                    };

                                    card.appendChild(thumb);
                                    card.appendChild(meta);
                                    card.appendChild(rmBtn);
                                    grid.appendChild(card);

                                    const chip = document.createElement('span');
                                    chip.className = 'att-live-chip';
                                    chip.textContent = (isImg ? '🖼 ' : '📄 ') + file.name;
                                    liveList.appendChild(chip);
                                });
                            }

                            function updatePreview() {
                                const title = document.getElementById('inputTitle').value;
                                const content = document.getElementById('inputContent').value;
                                
                                document.getElementById('cardPrevTitle').innerText = title.trim() || '<%= Lang.t(request, "Your bulletin title will appear here...", "Tajuk Buletin Mingguan Akan Dipaparkan Di Sini...") %>';
                                document.getElementById('cardPrevContent').innerText = content.trim() || '<%= Lang.t(request, "Weekly news, curriculum announcements, learning activities and friendly messages for families will appear here as you type...", "Kandungan berita mingguan, pengumuman kurikulum, makluman aktiviti pembelajaran, dan pesanan mesra untuk keluarga akan dipaparkan di bahagian ini secara langsung semasa anda menaip...") %>';
                                document.getElementById('charCount').innerText = content.length + ' <%= Lang.t(request, "characters", "aksara") %>';
                            }

                            function setCategory(catValue, catLabel, element) {
                                document.getElementById('selectedCategoryInput').value = catValue;
                                document.querySelectorAll('.cat-select-card').forEach(el => el.classList.remove('selected'));
                                element.classList.add('selected');
                                
                                const badge = document.getElementById('previewCatBadge');
                                const cardBadge = document.getElementById('cardPrevCat');
                                badge.innerText = catLabel;
                                cardBadge.innerText = catLabel;
                            }

                            function setAudience(aud, element) {
                                document.getElementById('selectedAudienceInput').value = aud;
                                document.querySelectorAll('.audience-card').forEach(el => el.classList.remove('selected'));
                                element.classList.add('selected');
                                
                                document.getElementById('cardPrevAud').innerText = '<%= Lang.t(request, "Audience:", "Sasaran:") %> ' + (AUDIENCE_LABELS[aud] || aud);
                            }

                            function applyTopic(title, categoryValue, sampleText) {
                                document.getElementById('inputTitle').value = title;
                                document.getElementById('inputContent').value = sampleText;
                                
                                const targetCard = document.querySelector('.cat-select-card[data-cat-value="' + categoryValue + '"]');
                                if (targetCard) {
                                    targetCard.click();
                                }
                                updatePreview();
                            }

                            function togglePin() {
                                const checkbox = document.getElementById('inputPinned');
                                checkbox.checked = !checkbox.checked;
                            }

                            window.onload = function() {
                                if(document.getElementById('inputTitle')) {
                                    updatePreview();
                                    renderAttachmentPreviews();
                                    const initAud = document.getElementById('selectedAudienceInput').value;
                                    document.getElementById('cardPrevAud').innerText = '<%= Lang.t(request, "Audience:", "Sasaran:") %> ' + (AUDIENCE_LABELS[initAud] || initAud);
                                }
                            }
                        </script>

                    <% } else { %>
                        <!-- ================= PAPARAN SUAPAN STANDARD ================= -->
                        <div class="neo-card" style="display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 20px;">
                            <div style="display: flex; gap: 16px; align-items: center;">
                                <div style="width: 54px; height: 54px; background: #FFD02C; border: 2.5px solid #2D3436; border-radius: 16px; display: flex; align-items: center; justify-content: center; box-shadow: 3px 3px 0px #2D3436;">
                                    <%= IconUtil.icon("Newspaper", "icon-lg") %>
                                </div>
                                <div>
                                    <h2 style="font-size: 1.6rem; font-weight: 900; margin: 0 0 4px 0;"><%= Lang.t(request, "Keedflix News &amp; Bulletins", "Berita &amp; Buletin Keedflix") %></h2>
                                    <p style="font-size: 0.85rem; font-weight: 600; color: #64748B; margin: 0;"><%= Lang.t(request, "Curriculum updates, reading &amp; counting activities. (Role:", "Kemas kini kurikulum, aktiviti membaca &amp; mengira. (Peranan:") %> <strong><%= roleLabel %></strong>)</p>
                                </div>
                            </div>

                            <% if (canCreate) { %>
                                <a href="NewsServlet?mode=create" class="btn-neo btn-yellow">
                                    <%= IconUtil.icon("Plus", "icon-sm") %>
                                    <span><%= Lang.t(request, "Create News", "Cipta Berita") %></span>
                                </a>
                            <% } %>
                        </div>

                        <!-- Bar Penapis Kategori -->
                        <div class="filter-bar-row">
                            <span class="filter-label">
                                <%= IconUtil.icon("Filter", "icon-xs") %>
                                <span><%= Lang.t(request, "Category:", "Kategori:") %></span>
                            </span>
                            <% 
                                String[] cats = {"All", "Alert", "Academic Focus", "Announcement", "Event", "Holiday"};
                                for (int i = 0; i < cats.length; i++) {
                                    String cat = cats[i];
                                    boolean isActive = selectedCategory.equalsIgnoreCase(cat);
                            %>
                                <a href="NewsServlet?category=<%= cat %>" class="filter-pill <%= isActive ? "active" : "" %>"><%= Lang.newsCategory(request, cat) %></a>
                            <% } %>
                        </div>

                        <!-- Grid Kad Berita (2 Kolum) -->
                        <div class="news-feed-grid">
                            <% 
                                boolean hasNews = false;
                                if (newsList != null) {
                                    for (News item : newsList) {
                                        if (!selectedCategory.equalsIgnoreCase("All") && !item.getNewsCategory().equalsIgnoreCase(selectedCategory)) continue;
                                        if (userRole.equalsIgnoreCase("Parent") && "Teachers".equalsIgnoreCase(item.getTargetAudience())) continue;
                                        hasNews = true;

                                        String catRaw = item.getNewsCategory() != null ? item.getNewsCategory() : "Academic Focus";
                                        String catDisplay = Lang.newsCategory(request, catRaw);
                                        String badgeClass = "badge-academic";
                                        String catIcon = "BookOpen";

                                        if ("Alert".equalsIgnoreCase(catRaw)) {
                                            badgeClass = "badge-alert";
                                            catIcon = "AlertTriangle";
                                        } else if ("Announcement".equalsIgnoreCase(catRaw)) {
                                            badgeClass = "badge-announcement";
                                            catIcon = "Bell";
                                        } else if ("Event".equalsIgnoreCase(catRaw)) {
                                            badgeClass = "badge-event";
                                            catIcon = "PartyPopper";
                                        } else if ("Holiday".equalsIgnoreCase(catRaw)) {
                                            badgeClass = "badge-holiday";
                                            catIcon = "Palmtree";
                                        } else if ("Nutrition".equalsIgnoreCase(catRaw)) {
                                            badgeClass = "badge-nutrition";
                                            catIcon = "Apple";
                                        }

                                        String audRaw = item.getTargetAudience() != null ? item.getTargetAudience() : "All";
                                        String audDisplay = Lang.t(request, "Everyone", "Semua");
                                        if ("Parents".equalsIgnoreCase(audRaw)) audDisplay = Lang.t(request, "Parents", "Ibu Bapa");
                                        else if ("Teachers".equalsIgnoreCase(audRaw)) audDisplay = Lang.t(request, "Teachers &amp; Staff", "Guru &amp; Staf");

                                        String rawAtt = (item.getNewsAttachment() != null) ? item.getNewsAttachment().trim() : "";
                                        String[] attArray = rawAtt.isEmpty() ? new String[0] : rawAtt.split(",");
                                        String teacherDisplay = newsDAOForName.getTeacherNameById(item.getTeacherID());
                            %>
                                <div class="feed-news-card news-card-clickable <%= item.isPinned() ? "is-pinned" : "" %>" 
                                     data-title="<%= item.getNewsTitle().replace("\"", "&quot;") %>"
                                     data-category="<%= catRaw %>"
                                     data-category-label="<%= catDisplay %>"
                                     data-audience="<%= audDisplay %>"
                                     data-content="<%= item.getNewsContent().replace("\"", "&quot;") %>"
                                     data-author="<%= teacherDisplay.replace("\"", "&quot;") %>"
                                     data-date="<%= item.getNewsDate() != null ? sdf.format(item.getNewsDate()) : "-" %>"
                                     data-pinned="<%= item.isPinned() %>"
                                     data-attachments="<%= rawAtt.replace("\"", "&quot;") %>"
                                     onclick="openDetailModalFromCard(this)">
                                    <div>
                                        <!-- Baris Lencana Atas & Butang Tindakan -->
                                        <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 14px; gap: 10px;">
                                            <div style="display: flex; gap: 8px; flex-wrap: wrap; align-items: center;">
                                                <span class="badge <%= badgeClass %>">
                                                    <%= IconUtil.icon(catIcon, "icon-xs") %>
                                                    <span><%= catDisplay %></span>
                                                </span>
                                                <% if (item.isPinned()) { %>
                                                    <span class="badge badge-pinned">
                                                        <%= IconUtil.icon("Pin", "icon-xs") %>
                                                        <span><%= Lang.t(request, "PINNED", "DISEMATKAN") %></span>
                                                    </span>
                                                <% } %>
                                                <span class="badge-aud"><%= Lang.t(request, "For:", "Sasaran:") %> <%= audDisplay %></span>
                                                <% if (attArray.length > 0) { %>
                                                    <span class="badge badge-att-count">
                                                        <%= IconUtil.icon("Paperclip", "icon-xs") %>
                                                        <span><%= attArray.length %></span>
                                                    </span>
                                                <% } %>
                                            </div>

                                            <!-- Butang Sunting / Padam -->
                                            <% if (canUpdate || canDelete) { %>
                                                <div style="display: flex; gap: 6px; flex-shrink: 0;" onclick="event.stopPropagation();">
                                                    <% if (canUpdate) { %>
                                                        <a href="NewsServlet?mode=edit&id=<%= item.getNewsID() %>" class="card-icon-btn" title="<%= Lang.t(request, "Edit", "Kemaskini") %>">
                                                            <%= IconUtil.icon("Edit2", "icon-xs") %>
                                                        </a>
                                                    <% } %>
                                                    <% if (canDelete) { %>
                                                        <button type="button" class="card-icon-btn card-icon-btn-danger"
                                                                data-news-id="<%= item.getNewsID() %>"
                                                                data-news-title="<%= item.getNewsTitle() == null ? "" : item.getNewsTitle().replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;") %>"
                                                                onclick="openDeleteNewsModal(this)" title="<%= Lang.t(request, "Delete", "Padam") %>">
                                                            <%= IconUtil.icon("Trash2", "icon-xs") %>
                                                        </button>
                                                    <% } %>
                                                </div>
                                            <% } %>
                                        </div>

                                        <!-- Tajuk -->
                                        <h3 class="feed-card-title"><%= item.getNewsTitle() %></h3>

                                        <!-- Petikan Kandungan -->
                                        <p class="feed-card-excerpt"><%= item.getNewsContent() %></p>

                                        <!-- Cip Lampiran (jika ada) -->
                                        <% if (attArray.length > 0) { %>
                                            <div style="display: flex; flex-wrap: wrap; gap: 6px; margin-top: 12px;">
                                                <% for (String attPath : attArray) {
                                                    String trimmedPath = attPath.trim();
                                                    if (trimmedPath.isEmpty()) continue;
                                                    String fileName = trimmedPath.substring(trimmedPath.lastIndexOf('/') + 1).replaceFirst("^\\d+_\\d+_", "");
                                                    boolean isImg = trimmedPath.toLowerCase().matches(".*\\.(jpg|jpeg|png|gif|webp)$");
                                                %>
                                                    <span class="att-live-chip">
                                                        <%= IconUtil.icon(isImg ? "Image" : "FileText", "icon-xs") %>
                                                        <span><%= fileName %></span>
                                                    </span>
                                                <% } %>
                                            </div>
                                        <% } %>
                                    </div>

                                    <!-- Pengaki Kad -->
                                    <div class="feed-card-footer">
                                        <span class="meta-item"><%= IconUtil.icon("User", "icon-xs") %> <%= teacherDisplay %></span>
                                        <span class="meta-item"><%= IconUtil.icon("Calendar", "icon-xs") %> <%= item.getNewsDate() != null ? sdf.format(item.getNewsDate()) : "-" %></span>
                                    </div>
                                </div>
                            <%      }
                                }
                                if (!hasNews) {
                            %>
                                <div class="empty-dashed-card" style="grid-column: 1 / -1;">
                                    <div style="color: #94A3B8; margin-bottom: 10px;">
                                        <%= IconUtil.icon("Newspaper", "icon-lg") %>
                                    </div>
                                    <h3 style="margin: 0 0 4px 0; font-size: 1.05rem; font-weight: 900; color: #2D3436;"><%= Lang.t(request, "No Bulletins Found", "Tiada Buletin Dijumpai") %></h3>
                                    <p style="margin: 0; font-size: 0.82rem; font-weight: 600; color: #64748B;"><%= Lang.t(request, "There are no weekly bulletins in this category yet.", "Belum ada sebarang buletin mingguan di dalam kategori ini.") %></p>
                                </div>
                            <% } %>
                        </div>
                    <% } %>

                </div>
            </div>
        </main>
    </div>

    <!-- MODAL PENGESAHAN PADAM BULETIN (ADMIN SAHAJA) -->
    <% if (canDelete) { %>
    <div class="nb-modal-overlay" id="deleteNewsModal" onclick="if (event.target === this) closeDeleteNewsModal()">
        <div class="nb-modal-card" role="dialog" aria-modal="true" aria-labelledby="deleteNewsHeading">
            <div class="nb-modal-head">
                <h3 id="deleteNewsHeading"><%= Lang.t(request, "Confirm Bulletin Deletion", "Sahkan Pemadaman Buletin") %></h3>
                <button type="button" class="nb-modal-close" onclick="closeDeleteNewsModal()" aria-label="<%= Lang.t(request, "Close", "Tutup") %>">&times;</button>
            </div>

            <p class="nb-modal-text">
                <%= Lang.t(request, "Are you sure you want to delete the bulletin", "Adakah anda pasti mahu memadam buletin") %> <strong id="delNewsLabel"></strong>?
                <%= Lang.t(request, "This action cannot be undone.", "Tindakan ini tidak boleh dibatalkan.") %>
            </p>

            <form action="NewsServlet" method="POST" style="margin: 0;">
                <input type="hidden" name="action" value="delete">
                <input type="hidden" id="delNewsID" name="newsID" value="">

                <div class="nb-modal-footer">
                    <button type="button" class="nb-pill-btn nb-btn-white" id="btnCancelDeleteNews" onclick="closeDeleteNewsModal()"><%= Lang.t(request, "Cancel", "Batal") %></button>
                    <button type="submit" class="nb-pill-btn nb-btn-coral"><%= Lang.t(request, "Yes, Delete Bulletin", "Ya, Padam Buletin") %></button>
                </div>
            </form>
        </div>
    </div>

    <script>
        function openDeleteNewsModal(btn) {
            document.getElementById('delNewsID').value = btn.dataset.newsId;
            document.getElementById('delNewsLabel').textContent = '"' + btn.dataset.newsTitle + '"';
            document.getElementById('deleteNewsModal').classList.add('show');
            document.getElementById('btnCancelDeleteNews').focus();
        }

        function closeDeleteNewsModal() {
            document.getElementById('deleteNewsModal').classList.remove('show');
        }

        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape') closeDeleteNewsModal();
        });
    </script>
    <% } %>

    <!-- MODAL BUTIRAN BULETIN -->
    <div id="newsDetailModal" class="modal-overlay" onclick="closeDetailModal(event)">
        <div class="modal-detail-card" onclick="event.stopPropagation();">
            <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 16px; gap: 12px;">
                <div style="display: flex; gap: 8px; flex-wrap: wrap; align-items: center;">
                    <span id="modalCatBadge" class="badge badge-academic"><%= Lang.t(request, "Category", "Kategori") %></span>
                    <span id="modalPinBadge" class="badge badge-pinned" style="display: none;">
                        <%= IconUtil.icon("Pin", "icon-xs") %> <%= Lang.t(request, "PINNED", "DISEMATKAN") %>
                    </span>
                    <span id="modalAudBadge" class="badge-aud"><%= Lang.t(request, "For: Everyone", "Sasaran: Semua") %></span>
                </div>
                <button type="button" onclick="closeDetailModalDirect()" style="background: #FFFFFF; border: 2.5px solid #2D3436; border-radius: 12px; font-weight: 900; width: 36px; height: 36px; cursor: pointer; box-shadow: 2px 2px 0px #2D3436; display: flex; align-items: center; justify-content: center;">
                    <%= IconUtil.icon("X", "icon-sm") %>
                </button>
            </div>

            <h2 id="modalTitle" style="font-size: 1.4rem; font-weight: 900; margin: 0 0 16px 0; color: #2D3436; line-height: 1.3;"><%= Lang.t(request, "News Title", "Tajuk Berita") %></h2>

            <div style="background: #FAF5EF; border: 2.5px solid #2D3436; border-radius: 16px; padding: 20px; margin-bottom: 18px;">
                <p id="modalContent" style="font-size: 0.95rem; font-weight: 600; color: #2D3436; line-height: 1.6; margin: 0; white-space: pre-line;"></p>
            </div>

            <!-- Bahagian Lampiran di dalam Modal Butiran -->
            <div id="modalAttachmentsSection" style="display: none; margin-bottom: 20px;">
                <div style="font-size: 0.8rem; font-weight: 900; color: #2D3436; margin-bottom: 10px; display: flex; align-items: center; gap: 6px;">
                    <%= IconUtil.icon("Paperclip", "icon-xs") %>
                    <span><%= Lang.t(request, "Images &amp; Documents", "Lampiran Gambar &amp; Dokumen") %></span>
                </div>
                <div id="modalAttachmentsGrid" class="modal-att-grid"></div>
            </div>

            <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1.5px solid #E2E8F0; padding-top: 14px; font-size: 0.8rem; font-weight: 700; color: #64748B;">
                <span class="meta-item"><%= IconUtil.icon("User", "icon-xs") %> <span id="modalAuthor"><%= Lang.t(request, "Teacher", "Nama Guru") %></span></span>
                <span class="meta-item"><%= IconUtil.icon("Calendar", "icon-xs") %> <span id="modalDate"><%= Lang.t(request, "Date", "Tarikh") %></span></span>
            </div>
        </div>
    </div>

    <!-- PEMAPAR GALERI GAMBAR (ZOOM + KIRI/KANAN) -->
    <div id="imageLightboxModal" class="lightbox-overlay" onclick="closeLightbox(event)">
        <div class="lightbox-topbar" onclick="event.stopPropagation();">
            <div class="lightbox-info">
                <span id="lbCounter" class="lightbox-counter">1 / 1</span>
                <span id="lbFilename" class="lightbox-filename">gambar.jpg</span>
            </div>
            <div class="lightbox-controls">
                <button type="button" class="lb-ctrl-btn" onclick="changeLightboxZoom(-0.35)" title="<%= Lang.t(request, "Zoom out", "Zum Keluar") %>">&minus;</button>
                <span id="lbZoomLabel" class="lb-zoom-level">100%</span>
                <button type="button" class="lb-ctrl-btn" onclick="changeLightboxZoom(0.35)" title="<%= Lang.t(request, "Zoom in", "Zum Masuk") %>">+</button>
                <button type="button" class="lb-ctrl-btn" onclick="resetLightboxZoom()" title="<%= Lang.t(request, "Reset size", "Tetapkan Semula Saiz") %>"><%= Lang.t(request, "Reset", "Set Semula") %></button>
                <button type="button" class="lb-ctrl-btn lb-close-btn" onclick="closeLightboxDirect()" title="<%= Lang.t(request, "Close", "Tutup") %>">&times;</button>
            </div>
        </div>

        <button type="button" id="lbPrevBtn" class="lb-nav-btn lb-prev" onclick="event.stopPropagation(); navigateLightbox(-1);" title="<%= Lang.t(request, "Previous image", "Gambar Sebelumnya") %>">&#8249;</button>

        <div class="lightbox-stage" onclick="event.stopPropagation();">
            <img id="lbImage" src="" alt="<%= Lang.t(request, "Preview", "Pratonton") %>" class="lightbox-img" onclick="toggleLightboxQuickZoom()">
        </div>

        <button type="button" id="lbNextBtn" class="lb-nav-btn lb-next" onclick="event.stopPropagation(); navigateLightbox(1);" title="<%= Lang.t(request, "Next image", "Gambar Seterusnya") %>">&#8250;</button>
    </div>

    <script>
        const FEED_CTX = '<%= request.getContextPath() %>';
        let currentLightboxImages = [];
        let currentLightboxIndex = 0;
        let currentZoom = 1;

        function openDetailModalFromCard(cardEl) {
            const title = cardEl.getAttribute('data-title') || '';
            const category = cardEl.getAttribute('data-category') || 'Academic Focus';
            const categoryLabel = cardEl.getAttribute('data-category-label') || '<%= Lang.t(request, "Academic Focus", "Fokus Akademik") %>';
            const audience = cardEl.getAttribute('data-audience') || '<%= Lang.t(request, "Everyone", "Semua") %>';
            const content = cardEl.getAttribute('data-content') || '';
            const author = cardEl.getAttribute('data-author') || '';
            const date = cardEl.getAttribute('data-date') || '';
            const pinned = cardEl.getAttribute('data-pinned') === 'true';
            const rawAttachments = cardEl.getAttribute('data-attachments') || '';

            document.getElementById('modalTitle').innerText = title;
            document.getElementById('modalContent').innerText = content;
            document.getElementById('modalAuthor').innerText = author;
            document.getElementById('modalDate').innerText = date;
            document.getElementById('modalAudBadge').innerText = '<%= Lang.t(request, "For:", "Sasaran:") %> ' + audience;

            const catBadge = document.getElementById('modalCatBadge');
            catBadge.innerText = categoryLabel;
            catBadge.className = 'badge';
            const catLower = category.toLowerCase();
            if (catLower === 'alert') {
                catBadge.classList.add('badge-alert');
            } else if (catLower === 'announcement') {
                catBadge.classList.add('badge-announcement');
            } else if (catLower === 'event') {
                catBadge.classList.add('badge-event');
            } else if (catLower === 'holiday') {
                catBadge.classList.add('badge-holiday');
            } else if (catLower === 'nutrition') {
                catBadge.classList.add('badge-nutrition');
            } else {
                catBadge.classList.add('badge-academic');
            }

            const pinBadge = document.getElementById('modalPinBadge');
            pinBadge.style.display = pinned ? 'inline-flex' : 'none';

            const attSection = document.getElementById('modalAttachmentsSection');
            const attGrid = document.getElementById('modalAttachmentsGrid');
            attGrid.innerHTML = '';

            const paths = rawAttachments.split(',').map(s => s.trim()).filter(Boolean);
            const imageItems = [];

            if (paths.length > 0) {
                attSection.style.display = 'block';
                paths.forEach(relPath => {
                    const fileUrl = FEED_CTX + '/' + relPath;
                    const cleanName = relPath.split('/').pop().replace(/^\d+_\d+_/, '');
                    const isImg = /\.(jpg|jpeg|png|gif|webp)$/i.test(relPath);

                    if (isImg) {
                        const imgIdx = imageItems.length;
                        imageItems.push({ url: fileUrl, name: cleanName });

                        const btnCard = document.createElement('button');
                        btnCard.type = 'button';
                        btnCard.className = 'modal-att-item';
                        btnCard.title = '<%= Lang.t(request, "Click to enlarge", "Klik untuk besarkan gambar") %>';
                        btnCard.onclick = function () {
                            openLightbox(imageItems, imgIdx);
                        };

                        const img = document.createElement('img');
                        img.src = fileUrl;
                        img.alt = cleanName;
                        img.className = 'modal-att-img';
                        btnCard.appendChild(img);

                        const label = document.createElement('div');
                        label.className = 'modal-att-name';
                        label.textContent = cleanName;
                        btnCard.appendChild(label);

                        attGrid.appendChild(btnCard);
                    } else {
                        const link = document.createElement('a');
                        link.href = fileUrl;
                        link.target = '_blank';
                        link.rel = 'noopener noreferrer';
                        link.className = 'modal-att-item';

                        const docBox = document.createElement('div');
                        docBox.className = 'modal-att-doc-badge';
                        docBox.textContent = cleanName.split('.').pop().toUpperCase();
                        link.appendChild(docBox);

                        const label = document.createElement('div');
                        label.className = 'modal-att-name';
                        label.textContent = cleanName;
                        link.appendChild(label);

                        attGrid.appendChild(link);
                    }
                });
            } else {
                attSection.style.display = 'none';
            }

            document.getElementById('newsDetailModal').style.display = 'flex';
        }

        function openLightbox(images, startIndex) {
            currentLightboxImages = images;
            currentLightboxIndex = startIndex;
            currentZoom = 1;
            updateLightboxView();
            document.getElementById('imageLightboxModal').style.display = 'flex';
        }

        function updateLightboxView() {
            if (!currentLightboxImages.length) return;
            const item = currentLightboxImages[currentLightboxIndex];
            const imgEl = document.getElementById('lbImage');
            imgEl.src = item.url;
            imgEl.alt = item.name;
            imgEl.style.transform = 'scale(' + currentZoom + ')';
            imgEl.style.cursor = currentZoom > 1 ? 'zoom-out' : 'zoom-in';

            document.getElementById('lbCounter').textContent = (currentLightboxIndex + 1) + ' / ' + currentLightboxImages.length;
            document.getElementById('lbFilename').textContent = item.name;
            document.getElementById('lbZoomLabel').textContent = Math.round(currentZoom * 100) + '%';

            const showArrows = currentLightboxImages.length > 1 ? 'flex' : 'none';
            document.getElementById('lbPrevBtn').style.display = showArrows;
            document.getElementById('lbNextBtn').style.display = showArrows;
        }

        function navigateLightbox(step) {
            if (currentLightboxImages.length <= 1) return;
            currentLightboxIndex = (currentLightboxIndex + step + currentLightboxImages.length) % currentLightboxImages.length;
            currentZoom = 1;
            updateLightboxView();
        }

        function changeLightboxZoom(delta) {
            currentZoom = Math.min(3, Math.max(0.5, +(currentZoom + delta).toFixed(2)));
            updateLightboxView();
        }

        function resetLightboxZoom() {
            currentZoom = 1;
            updateLightboxView();
        }

        function toggleLightboxQuickZoom() {
            currentZoom = currentZoom > 1 ? 1 : 1.85;
            updateLightboxView();
        }

        function closeLightbox(e) {
            if (e.target.id === 'imageLightboxModal') {
                closeLightboxDirect();
            }
        }

        function closeLightboxDirect() {
            document.getElementById('imageLightboxModal').style.display = 'none';
            currentZoom = 1;
        }

        function closeDetailModal(e) {
            if (e.target.id === 'newsDetailModal') {
                document.getElementById('newsDetailModal').style.display = 'none';
            }
        }

        function closeDetailModalDirect() {
            document.getElementById('newsDetailModal').style.display = 'none';
        }

        document.addEventListener('keydown', function (e) {
            const lb = document.getElementById('imageLightboxModal');
            if (lb && lb.style.display === 'flex') {
                if (e.key === 'ArrowLeft') navigateLightbox(-1);
                else if (e.key === 'ArrowRight') navigateLightbox(1);
                else if (e.key === 'Escape') closeLightboxDirect();
                else if (e.key === '+' || e.key === '=') changeLightboxZoom(0.25);
                else if (e.key === '-') changeLightboxZoom(-0.25);
            }
        });

        document.getElementById('imageLightboxModal').addEventListener('wheel', function (e) {
            e.preventDefault();
            changeLightboxZoom(e.deltaY < 0 ? 0.2 : -0.2);
        }, { passive: false });
    </script>

    <jsp:include page="icons.jsp" />
</body>
</html>