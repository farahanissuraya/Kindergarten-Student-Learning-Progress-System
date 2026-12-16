<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*"%>
<%@ page import="bean.Teacher"%>
<%@ page import="util.IconUtil"%>
<%@ page import="dao.ClassDAO"%>
<%!
    private String esc(Object o) {
        if (o == null) return "";
        return o.toString().replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }

    /** "Clara Davis" -> "CD", "Daisy" -> "D" */
    private String initials(String name) {
        if (name == null || name.trim().isEmpty()) return "?";
        String[] parts = name.trim().split("\\s+");
        String s = parts[0].substring(0, 1);
        if (parts.length > 1) s += parts[1].substring(0, 1);
        return s.toUpperCase();
    }

    /** Umur ikut nama kelas (sama seperti Papan Pemuka admin). */
    private String ageLabel(String className) {
        if (className != null && className.contains("4")) return "4 tahun";
        if (className != null && className.contains("6")) return "6 tahun";
        return "5 tahun";
    }

    /** "Kindergarten 5B" -> "5B" */
    private String shortName(String className) {
        if (className == null) return "";
        return className.trim().replaceFirst("(?i)^kindergarten\\s+", "");
    }

    private static final String[] BULAN = {"Jan", "Feb", "Mac", "Apr", "Mei", "Jun", "Jul", "Ogo", "Sep", "Okt", "Nov", "Dis"};

    /** 2026-01-05 -> "5 Jan 2026" */
    private String tarikh(java.util.Date d) {
        if (d == null) return "-";
        Calendar cal = Calendar.getInstance();
        cal.setTime(d);
        return cal.get(Calendar.DAY_OF_MONTH) + " " + BULAN[cal.get(Calendar.MONTH)] + " " + cal.get(Calendar.YEAR);
    }

    /** Ikon "tukar" (anak panah dua hala) */
    private static final String SWAP_ICON =
        "<svg class=\"cl-svg\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"M8 3 4 7l4 4\"/><path d=\"M4 7h16\"/><path d=\"m16 21 4-4-4-4\"/><path d=\"M20 17H4\"/></svg>";
%>
<%
    @SuppressWarnings("unchecked")
    List<bean.Class> classList = (List<bean.Class>) request.getAttribute("classList");
    @SuppressWarnings("unchecked")
    List<Teacher> teachers = (List<Teacher>) request.getAttribute("teachers");
    @SuppressWarnings("unchecked")
    Map<Integer, String> teacherNames = (Map<Integer, String>) request.getAttribute("teacherNames");
    @SuppressWarnings("unchecked")
    Map<Integer, Integer> assessed = (Map<Integer, Integer>) request.getAttribute("assessed");
    String loadError = (String) request.getAttribute("loadError");
    int weekNo = request.getAttribute("weekNo") != null ? (Integer) request.getAttribute("weekNo") : 1;

    // Halaman ini mesti dibuka melalui ClassServlet
    if (classList == null && loadError == null) {
        response.sendRedirect(request.getContextPath() + "/ClassServlet");
        return;
    }
    if (classList == null) classList = new ArrayList<>();
    if (teachers == null) teachers = new ArrayList<>();
    if (teacherNames == null) teacherNames = new HashMap<>();
    if (assessed == null) assessed = new HashMap<>();

    // Kelas yang dikendalikan oleh setiap guru
    Map<Integer, List<bean.Class>> classesByTeacher = new HashMap<>();
    for (bean.Class c : classList) {
        if (c.getTeacherID() > 0) {
            classesByTeacher.computeIfAbsent(c.getTeacherID(), k -> new ArrayList<>()).add(c);
        }
    }

    int thisYear = Calendar.getInstance().get(Calendar.YEAR);
    String msg = request.getParameter("msg");
    String err = request.getParameter("error");
%>
<%
    // Jumlah murid & guru yang belum ada kelas
    int totalStudents = 0;
    for (bean.Class c : classList) totalStudents += c.getStudentCount();
    int freeTeachers = 0;
    for (Teacher t : teachers) {
        if (!classesByTeacher.containsKey(t.getTeacherID())) freeTeachers++;
    }
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Kelas - Keedflix Centre</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@500;600;700;800&display=swap">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/icons.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/class.css?v=6">
</head>
<body>

<div class="app-layout">
    <aside class="app-sidebar-wrapper">
        <% request.setAttribute("activeTab", "class"); %>
        <jsp:include page="sidebar.jsp" />
    </aside>

    <main class="app-main-wrapper">
        <div class="app-header-wrapper">
            <jsp:include page="header.jsp" />
        </div>

        <div class="app-content-body">
            <div class="cl-page">

                <!-- ================= TAJUK ================= -->
                <div class="cl-top">
                    <div>
                        <div class="cl-kicker">PENGURUSAN KELAS</div>
                        <h1 class="cl-title">Kelas</h1>
                        <p class="cl-subtitle">Kelas yang didaftar, bilangan murid berdaftar dan guru yang mengendalikan.</p>
                    </div>
                    <button type="button" class="cl-btn cl-btn-coral" onclick="openAddDialog()"
                            <%= freeTeachers == 0 ? "disabled title=\"Tiada guru yang belum ada kelas. Daftar guru baharu di menu Guru dahulu.\"" : "" %>>
                        <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 5v14"/><path d="M5 12h14"/></svg>
                        <span>Tambah kelas</span>
                    </button>
                </div>

                <!-- ================= MESEJ ================= -->
                <% if (loadError != null) { %>
                    <div class="cl-alert cl-alert-error"><%= esc(loadError) %></div>
                <% } %>
                <% if ("added".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success">Kelas baharu berjaya ditambah.</div>
                <% } else if ("changed".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success">Guru kelas berjaya ditukar.</div>
                <% } else if ("swapped".equals(msg)) { %>
                    <div class="cl-alert cl-alert-success">Kedua-dua guru berjaya bertukar kelas.</div>
                <% } else if ("duplicate".equals(err)) { %>
                    <div class="cl-alert cl-alert-error">Nama kelas itu sudah wujud untuk tahun yang sama. Sila guna nama lain.</div>
                <% } else if ("noTeacher".equals(err)) { %>
                    <div class="cl-alert cl-alert-error">Setiap kelas mesti ada seorang guru kelas. Sila pilih guru.</div>
                <% } else if ("teacherBusy".equals(err)) { %>
                    <div class="cl-alert cl-alert-error">Guru yang dipilih sudah ada kelas. Pilih guru yang belum ada kelas.</div>
                <% } else if ("invalid".equals(err)) { %>
                    <div class="cl-alert cl-alert-error">Sila isi nama kelas dan tahun akademik yang sah.</div>
                <% } else if (err != null) { %>
                    <div class="cl-alert cl-alert-error">Maaf, perubahan tidak dapat disimpan. Sila cuba lagi.</div>
                <% } %>
                <% if (teachers.isEmpty()) { %>
                    <div class="cl-alert cl-alert-error">Belum ada guru berdaftar. Daftar guru dahulu di menu <strong>Guru</strong> sebelum menambah kelas.</div>
                <% } else if (freeTeachers == 0) { %>
                    <div class="cl-alert cl-alert-warn">Semua guru sudah ada kelas. Untuk tambah kelas baharu, daftar guru baharu di menu <strong>Guru</strong> dahulu.</div>
                <% } %>

                <!-- ================= SENARAI KELAS ================= -->
                <section class="cl-card">
                    <div class="cl-card-head">
                        <h2 class="cl-card-title">Senarai kelas</h2>
                        <span class="cl-pill"><%= classList.size() %> KELAS</span>
                    </div>

                    <div class="cl-thead cl-grid-classes">
                        <span>KELAS</span>
                        <span>MURID BERDAFTAR</span>
                        <span>GURU YANG MENGENDALIKAN</span>
                        <span>TINDAKAN</span>
                    </div>

                    <div class="cl-rows">
                        <% if (classList.isEmpty()) { %>
                            <div class="cl-empty">Belum ada kelas. Tekan <strong>Tambah kelas</strong> untuk mula.</div>
                        <% } %>
                        <% for (bean.Class c : classList) {
                               boolean hasTeacher = c.getTeacherID() > 0;
                               String tName = hasTeacher ? teacherNames.getOrDefault(c.getTeacherID(), "Guru #" + c.getTeacherID()) : "";
                               String detailUrl = request.getContextPath() + "/ClassServlet?classId=" + c.getClassID(); %>
                            <div class="cl-row cl-grid-classes">
                                <div class="cl-cell">
                                    <a class="cl-class-link" href="<%= detailUrl %>"><%= esc(c.getClassName()) %></a>
                                    <div class="cl-age"><%= ageLabel(c.getClassName()) %></div>
                                </div>
                                <div class="cl-cell cl-seat">
                                    <span class="cl-num"><%= c.getStudentCount() %> / <%= ClassDAO.MAX_STUDENTS %></span>
                                    <% if (c.getStudentCount() >= ClassDAO.MAX_STUDENTS) { %>
                                        <span class="cl-pill cl-pill-peach">PENUH</span>
                                    <% } %>
                                </div>

                                <div class="cl-cell">
                                    <% if (hasTeacher) { %>
                                        <span class="cl-person">
                                            <span class="cl-avatar"><%= esc(initials(tName)) %></span>
                                            <span class="cl-person-name"><%= esc(tName) %></span>
                                        </span>
                                    <% } else { %>
                                        <span class="cl-pill cl-pill-peach">BELUM ADA GURU</span>
                                    <% } %>
                                </div>
                                <div class="cl-cell cl-actions">
                                    <a class="cl-btn cl-btn-sm" href="<%= detailUrl %>">Lihat murid</a>
                                    <button type="button" class="cl-btn cl-btn-sm"
                                            data-class-id="<%= c.getClassID() %>"
                                            data-class-name="<%= esc(c.getClassName()) %>"
                                            data-teacher-id="<%= c.getTeacherID() %>"
                                            data-teacher-name="<%= esc(tName) %>"
                                            data-students="<%= c.getStudentCount() %>"
                                            data-assessed="<%= assessed.getOrDefault(c.getClassID(), 0) %>"
                                            onclick="openTeacherDialog(this, 'list')">
                                        <%= hasTeacher ? "Tukar guru" : "Tetapkan guru" %>
                                    </button>
                                </div>
                            </div>
                        <% } %>
                    </div>

                    <p class="cl-footnote">
                        Jumlah <%= totalStudents %> murid. Had setiap kelas ialah <%= ClassDAO.MAX_STUDENTS %> murid.
                        <% if (freeTeachers > 0) { %>
                            <%= freeTeachers %> guru berdaftar belum ditugaskan ke mana-mana kelas; tugaskan melalui Tukar guru pada kelas.
                        <% } else { %>
                            Semua guru berdaftar sudah ditugaskan ke kelas.
                        <% } %>
                    </p>
                </section>

            </div>
        </div>
    </main>
</div>


<%-- Data guru untuk JavaScript (dibaca melalui dataset, jadi nama dengan simbol pelik tetap selamat) --%>
<ul id="clTeacherData" hidden>
    <% for (Teacher t : teachers) {
           List<bean.Class> handled = classesByTeacher.getOrDefault(t.getTeacherID(), new ArrayList<>());
           StringBuilder ids = new StringBuilder();
           StringBuilder names = new StringBuilder();
           for (bean.Class hc : handled) {
               if (ids.length() > 0) { ids.append("|"); names.append("|"); }
               ids.append(hc.getClassID());
               names.append(hc.getClassName());
           } %>
        <li data-id="<%= t.getTeacherID() %>" data-name="<%= esc(t.getTeacherName()) %>"
            data-class-ids="<%= ids %>" data-class-names="<%= esc(names.toString()) %>"></li>
    <% } %>
</ul>

<!-- ================= DIALOG: TUKAR GURU KELAS ================= -->
<dialog id="teacherDialog" class="cl-modal" aria-labelledby="tdTitle">
    <form method="POST" action="${pageContext.request.contextPath}/ClassServlet" class="cl-modal-form">
        <input type="hidden" name="action" id="tdAction" value="changeTeacher">
        <input type="hidden" name="otherClassID" id="tdOtherClassID" value="">
        <input type="hidden" name="classID" id="tdClassID" value="">
        <input type="hidden" name="from" id="tdFrom" value="">

        <div class="cl-modal-head">
            <div>
                <span class="cl-chip-yellow" id="tdChip"></span>
                <h2 class="cl-modal-title" id="tdTitle">Tukar guru kelas</h2>
            </div>
            <button type="button" class="cl-close" onclick="closeDialog('teacherDialog')" aria-label="Tutup">
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>
            </button>
        </div>

        <div class="cl-current">
            <span class="cl-avatar" id="tdCurAv"></span>
            <strong class="cl-current-name" id="tdCurName"></strong>
            <span class="cl-current-tag" id="tdCurTag">GURU SEMASA</span>
            <span class="cl-pill cl-pill-cream" id="tdCurCount"></span>
        </div>

        <p class="cl-field-label">Pilih guru baharu</p>
        <div class="cl-options" id="tdOptions"></div>
        <p class="cl-options-empty" id="tdNoOptions" hidden>Semua guru lain sudah ada kelas. Daftar guru baharu di menu Guru dahulu.</p>

        <div class="cl-preview" id="tdPreview" hidden>
            <div class="cl-preview-label">SELEPAS DITUKAR</div>
            <p class="cl-preview-change" id="tdPreviewChange"></p>
            <p class="cl-preview-note" id="tdPreviewNote"></p>
        </div>

        <div class="cl-modal-actions">
            <button type="button" class="cl-btn" onclick="closeDialog('teacherDialog')">Batal</button>
            <button type="submit" class="cl-btn cl-btn-yellow" id="tdSubmit" disabled>
                <span>Sahkan pertukaran</span>
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>
            </button>
        </div>
    </form>
</dialog>

<!-- ================= DIALOG: TAMBAH KELAS ================= -->
<dialog id="addDialog" class="cl-modal" aria-labelledby="adTitle">
    <form method="POST" action="${pageContext.request.contextPath}/ClassServlet" class="cl-modal-form">
        <input type="hidden" name="action" value="addClass">

        <div class="cl-modal-head">
            <div>
                <span class="cl-chip-yellow">KELAS BAHARU</span>
                <h2 class="cl-modal-title" id="adTitle">Tambah kelas</h2>
            </div>
            <button type="button" class="cl-close" onclick="closeDialog('addDialog')" aria-label="Tutup">
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>
            </button>
        </div>

        <div class="cl-field-row">
            <label class="cl-field">
                <span class="cl-field-label">Nama kelas</span>
                <input type="text" class="cl-input" name="className" maxlength="50" required placeholder="Contoh: Kindergarten 5C">
            </label>
            <label class="cl-field cl-field-year">
                <span class="cl-field-label">Tahun akademik</span>
                <input type="number" class="cl-input" name="academicYear" min="2000" max="2100" required value="<%= thisYear %>">
            </label>
        </div>

        <p class="cl-field-label">Pilih guru kelas</p>
        <div class="cl-options" id="adOptions"></div>
        <p class="cl-options-empty" id="adNoOptions" hidden>Semua guru sudah ada kelas. Daftar guru baharu di menu Guru dahulu.</p>

        <div class="cl-modal-actions">
            <button type="button" class="cl-btn" onclick="closeDialog('addDialog')">Batal</button>
            <button type="submit" class="cl-btn cl-btn-yellow" id="adSubmit" disabled>
                <span>Tambah kelas</span>
                <svg class="cl-svg" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>
            </button>
        </div>
    </form>
</dialog>

<script>
    var WEEK_NO = <%= weekNo %>;

    var TEACHERS = Array.prototype.map.call(document.querySelectorAll("#clTeacherData li"), function (li) {
        return {
            id: li.dataset.id,
            name: li.dataset.name,
            classIds: li.dataset.classIds ? li.dataset.classIds.split("|") : [],
            classNames: li.dataset.classNames ? li.dataset.classNames.split("|") : []
        };
    });

    function findTeacher(id) {
        for (var i = 0; i < TEACHERS.length; i++) {
            if (TEACHERS[i].id === String(id)) return TEACHERS[i];
        }
        return null;
    }

    function initialsOf(name) {
        var parts = (name || "").trim().split(/\s+/);
        if (!parts[0]) return "?";
        return (parts[0].charAt(0) + (parts[1] ? parts[1].charAt(0) : "")).toUpperCase();
    }

    function el(tag, cls, text) {
        var e = document.createElement(tag);
        if (cls) e.className = cls;
        if (text !== undefined) e.textContent = text;
        return e;
    }

    function closeDialog(id) {
        document.getElementById(id).close();
    }

    /* Bina pilihan guru. Guru yang belum ada kelas disusun dahulu dan dipilih secara automatik. Guru yang sudah ada kelas dikunci,
       kecuali canSwap = true: guru yang ada satu kelas boleh bertukar kelas sesama sendiri. */
    function buildOptions(box, submitBtn, excludeId, onPick, onlyFree, canSwap) {
        box.innerHTML = "";
        // onlyFree = true: tunjuk guru yang belum ada kelas sahaja (borang Tambah kelas)
        var list = TEACHERS.filter(function (t) {
            return t.id !== String(excludeId) && (!onlyFree || t.classIds.length === 0);
        });
        list.sort(function (a, b) {
            if ((a.classIds.length === 0) !== (b.classIds.length === 0)) return a.classIds.length === 0 ? -1 : 1;
            return a.name.localeCompare(b.name);
        });

        var first = null, pickable = 0, swapHead = false;
        list.forEach(function (t) {
            var free = t.classIds.length === 0;
            var swap = !free && !!canSwap && t.classIds.length === 1;
            if (free || swap) pickable++;
            if (swap && !swapHead) {
                if (!first) box.appendChild(el("p", "cl-options-none", "Tiada guru yang belum ada kelas buat masa ini."));
                box.appendChild(el("p", "cl-options-head", "Atau tukar kelas sesama sendiri"));
                swapHead = true;
            }
            var label = el("label", "cl-option" + (free || swap ? "" : " is-locked"));
            var radio = el("input");
            radio.type = "radio";
            radio.name = "teacherID";
            radio.value = t.id;
            radio.required = true;
            radio.disabled = !free && !swap;   // sudah ada kelas: dikunci

            var text = el("span", "cl-option-text");
            text.appendChild(el("strong", "", t.name));
            text.appendChild(el("small", "", free ? "Belum ditugaskan ke kelas" : (swap ? "Sekarang mengendalikan " : "Sudah mengendalikan ") + t.classNames.join(", ")));

            var chip = el("span", "cl-pill " + (free ? "cl-pill-mint" : swap ? "cl-pill-peach" : "cl-pill-cream"),
                          free ? "BOLEH DIPILIH" : swap ? "TUKAR SESAMA" : "ADA KELAS");

            label.appendChild(radio);
            label.appendChild(el("span", "cl-radio"));
            label.appendChild(text);
            label.appendChild(chip);
            box.appendChild(label);

            radio.addEventListener("change", function () {
                box.querySelectorAll(".cl-option").forEach(function (o) { o.classList.remove("selected"); });
                label.classList.add("selected");
                submitBtn.disabled = false;
                if (onPick) onPick(t);
            });
            if (free && !first) first = radio;
        });

        submitBtn.disabled = true;
        if (first) {
            first.checked = true;
            first.dispatchEvent(new Event("change"));
        }
        // Bilangan guru yang boleh dipilih
        return pickable;
    }

    /* Buka dialog Tukar guru dari butang yang ada data-* kelas */
    function openTeacherDialog(btn, from) {
        var d = btn.dataset;
        var students = parseInt(d.students, 10) || 0;
        var done = parseInt(d.assessed, 10) || 0;
        var curId = d.teacherId;
        var cur = curId !== "0" ? findTeacher(curId) : null;
        var curName = curId !== "0" ? (d.teacherName || (cur ? cur.name : "")) : "";

        document.getElementById("tdClassID").value = d.classId;
        document.getElementById("tdFrom").value = from || "";
        document.getElementById("tdChip").textContent = d.className;
        document.getElementById("tdCurAv").textContent = curName ? initialsOf(curName) : "?";
        document.getElementById("tdCurName").textContent = curName || "Belum ada guru kelas";
        document.getElementById("tdCurTag").hidden = !curName;
        document.getElementById("tdCurCount").textContent = students + " MURID";

        var preview = document.getElementById("tdPreview");
        preview.hidden = true;

        var count = buildOptions(document.getElementById("tdOptions"), document.getElementById("tdSubmit"), curId, function (t) {
            var change = document.getElementById("tdPreviewChange");
            change.innerHTML = "";
            change.appendChild(el("strong", "", d.className));
            change.appendChild(document.createTextNode(": " + (curName || "Belum ada guru") + " "));
            change.appendChild(el("span", "cl-arrow", "→"));
            change.appendChild(document.createTextNode(" "));
            change.appendChild(el("strong", "", t.name));

            // Guru yang sudah ada kelas: kedua-dua guru bertukar kelas serentak
            var swap = t.classIds.length > 0;
            document.getElementById("tdAction").value = swap ? "swapTeachers" : "changeTeacher";
            document.getElementById("tdOtherClassID").value = swap ? t.classIds[0] : "";
            if (swap) {
                change.appendChild(el("br"));
                change.appendChild(el("strong", "", t.classNames[0]));
                change.appendChild(document.createTextNode(": " + t.name + " "));
                change.appendChild(el("span", "cl-arrow", "→"));
                change.appendChild(document.createTextNode(" "));
                change.appendChild(el("strong", "", curName));
                document.getElementById("tdPreviewNote").textContent =
                    "Kedua-dua guru bertukar kelas serentak. Penilaian murid yang sudah disimpan tidak berubah.";
                preview.hidden = false;
                return;
            }

            var note = "";
            if (curName) {
                var others = [];
                if (cur) {
                    cur.classIds.forEach(function (cid, i) {
                        if (cid !== String(d.classId)) others.push(cur.classNames[i]);
                    });
                }
                note = others.length === 0
                    ? curName + " tidak lagi mengendalikan kelas. "
                    : curName + " masih mengendalikan " + others.join(", ") + ". ";
            }
            if (done > 0) {
                note += "Draf penilaian Minggu " + WEEK_NO + " (" + done + " daripada " + students +
                        " murid) kekal dan boleh disambung oleh guru baharu.";
            } else {
                note += "Penilaian Minggu " + WEEK_NO + " belum bermula, jadi guru baharu boleh mula dari awal.";
            }
            document.getElementById("tdPreviewNote").textContent = note;
            preview.hidden = false;
        }, false, !!curName);
        document.getElementById("tdNoOptions").hidden = count > 0;

        document.getElementById("teacherDialog").showModal();
    }

    function openAddDialog() {
        var form = document.querySelector("#addDialog form");
        form.reset();
        var count = buildOptions(document.getElementById("adOptions"), document.getElementById("adSubmit"), null, null, true);
        document.getElementById("adNoOptions").hidden = count > 0;
        document.getElementById("addDialog").showModal();
        form.querySelector("[name=className]").focus();
    }

    // Klik di luar kotak dialog untuk tutup
    document.querySelectorAll(".cl-modal").forEach(function (dlg) {
        dlg.addEventListener("click", function (e) {
            if (e.target === dlg) dlg.close();
        });
    });
</script>
<jsp:include page="icons.jsp" />
</body>
</html>
