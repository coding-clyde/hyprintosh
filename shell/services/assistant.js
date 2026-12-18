.pragma library

// Intérprete de órdenes del Asistente (español e inglés). Js puro, probado con node.
// plan(texto) NO ejecuta nada: devuelve un plan. check(plan, permisos) decide si se puede ejecutar y si hace falta
// confirmación. Assistant.qml ejecuta el plan: acciones con Actions.run, recordatorios con Reminders.addText,
// búsquedas con Spotlight (archivos) o curl (web).

var PERMISSION_CATEGORIES = [
    { value: "system", text: "Sistema: volumen, brillo, No molestar, modos, tema, energía, bloqueo" },
    { value: "apps", text: "Aplicaciones y enlaces: abrir apps, URLs y carpetas" },
    { value: "windows", text: "Ventanas y paneles: snap, capturas y paneles" },
    { value: "devices", text: "Dispositivos: enviar texto por KDE Connect" },
    { value: "reminders", text: "Recordatorios" },
    { value: "search", text: "Búsquedas: archivos (contenido) y la web" },
    { value: "commands", text: "Comandos: ejecutar, instalar, apagar y reiniciar (confirmación siempre)" }
];
var DEFAULT_PERMISSIONS = { system: true, apps: true, windows: true, devices: true, reminders: true, search: true, commands: false };

function fold(s) {
    return String(s || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
        .replace(/[¿?¡!.,;:]+/g, " ").replace(/\s+/g, " ").trim();
}

function numberIn(f) { var m = /(\d{1,3})/.exec(f); return m ? parseInt(m[1], 10) : null; }

function ok(kind, extra) { return Object.assign({ ok: true, kind: kind, actions: [], category: "system", risk: "low", confirm: false, reply: "", summary: "" }, extra || {}); }
function fail(msg) { return { ok: false, kind: "unknown", actions: [], category: "system", risk: "low", confirm: false, reply: msg, summary: "" }; }
function act(actions, category, summary, extra) { return ok("actions", Object.assign({ actions: actions, category: category, summary: summary }, extra || {})); }

var HELP = "Puedo abrir apps, cambiar volumen y brillo, activar No molestar o los modos, ajustar ventanas, "
    + "buscar archivos y en internet, crear recordatorios y hacer capturas. Ejemplo: «abre firefox», «pon el volumen al 40».";

var DIRS = { descargas: "~/Descargas", downloads: "~/Downloads", documentos: "~/Documentos", documents: "~/Documentos", "carpeta personal": "~/", home: "~/" };

// Interpreta una orden. Devuelve { ok, kind, actions, category, risk, confirm, reply, summary, text, query }.
// kind: actions | reminder | web | files | reply | unknown
function plan(input) {
    var t = String(input || "").trim().replace(/\s+/g, " ");
    var f = fold(t);
    var m, n, mode, pos, rest;
    if (f === "") return fail("Escribe una orden.");

    // Recordatorios: el texto restante lo interpreta Reminders (fechas en español).
    if ((m = /^(recu[eé]rdame|remind me)\s+/i.exec(t))) {
        rest = t.slice(m[0].length).trim();
        if (rest === "") return fail("¿Qué quieres que te recuerde?");
        return ok("reminder", { category: "reminders", text: rest, summary: "Recordatorio: " + rest });
    }

    // Preguntas de información: a la web.
    if (/^(que es|que son|quien es|quien fue|cual es|cuales son|cuanto cuesta|cuando|donde esta|what is|what are|who is|who was|when is|where is)\b/.test(f)) {
        return ok("web", { category: "search", query: t, summary: "Buscar en la web: " + t });
    }
    if (/^busca(r)? .+ en (la )?(web|internet)$/.test(f) || /^(search|look up|google) .+ (on|in) (the )?(web|internet)$/.test(f)) {
        var q = t.replace(/^(busca(r)?|search|look up|google)\s+(for\s+)?/i, "").replace(/\s+(en|on|in)\s+(la\s+|the\s+)?(web|internet)$/i, "").trim();
        if (q === "") return fail("¿Qué busco?");
        return ok("web", { category: "search", query: q, summary: "Buscar en la web: " + q });
    }

    // Búsqueda de contenido o nombres de archivo.
    if ((m = /^(busca|buscar|search|find)\s+(archivos|ficheros|documentos|files)\b\s*(sobre|de|con|que contengan|about|for|containing)?\s*/i.exec(t))) {
        var fq = t.slice(m[0].length).trim();
        if (fq === "") return fail("¿Qué archivos busco?");
        return ok("files", { category: "search", query: fq, summary: "Buscar archivos sobre «" + fq + "»" });
    }
    if ((m = /^(busca|buscar|search|find)\s+(.+)$/i.exec(t))) {
        return ok("files", { category: "search", query: m[2].trim(), summary: "Buscar archivos «" + m[2].trim() + "»" });
    }

    if (/captura|screenshot|screen shot/.test(f)) {
        return act([{ type: "panel", name: "screenshot" }], "windows", "Abrir captura de pantalla");
    }

    if (/no molestar|do not disturb|\bdnd\b/.test(f)) {
        mode = /(desactiva|apaga|quita|quitar|turn off|disable)/.test(f) ? "off" : /(activa|enciende|pon|turn on|enable)/.test(f) ? "on" : "toggle";
        var dl = { off: "Desactivar", on: "Activar", toggle: "Alternar" }[mode];
        return act([{ type: "dnd", mode: mode }], "system", dl + " No molestar");
    }

    if (/modo (de )?juego|game mode/.test(f)) {
        if (/(sal|salir|sale|desactiva|quita|turn off|exit|stop)/.test(f)) return act([{ type: "mode", name: "off" }], "system", "Salir del modo juego");
        return act([{ type: "mode", name: "game" }], "system", "Activar modo juego");
    }
    if (/modo (de )?presentacion|presentation mode/.test(f)) {
        if (/(sal|salir|sale|desactiva|quita|turn off|exit|stop)/.test(f)) return act([{ type: "mode", name: "off" }], "system", "Salir del modo presentación");
        return act([{ type: "mode", name: "presentation" }], "system", "Activar modo presentación");
    }

    if (/tema|theme|modo (oscuro|claro)|dark mode|light mode/.test(f)) {
        if (/oscuro|dark/.test(f)) return act([{ type: "theme", mode: "dark" }], "system", "Tema oscuro");
        if (/claro|light/.test(f)) return act([{ type: "theme", mode: "light" }], "system", "Tema claro");
        if (/alterna|cambia|toggle|switch/.test(f)) return act([{ type: "theme", mode: "toggle" }], "system", "Alternar tema");
    }

    if (/brillo|brightness/.test(f)) {
        n = numberIn(f);
        if (/(sube|subir|aumenta|up|increase|raise)/.test(f)) return act([{ type: "brightness", mode: "up", value: n === null ? 10 : n }], "system", "Subir brillo " + (n === null ? 10 : n) + " %");
        if (/(baja|bajar|disminuye|down|decrease|lower)/.test(f)) return act([{ type: "brightness", mode: "down", value: n === null ? 10 : n }], "system", "Bajar brillo " + (n === null ? 10 : n) + " %");
        if (n !== null) return act([{ type: "brightness", mode: "set", value: n }], "system", "Brillo al " + n + " %");
        return fail("¿A qué porcentaje pongo el brillo?");
    }

    if (/volumen|volume|sonido|audio|silencio|silencia|mute/.test(f)) {
        n = numberIn(f);
        if (/(quita|quitar|desactiva)\s+(el\s+)?silencio|desilencia|unmute|quita el mute/.test(f)) return act([{ type: "volume", mode: "unmute" }], "system", "Quitar silencio");
        if (/silencia|mute/.test(f)) return act([{ type: "volume", mode: "mute" }], "system", "Silenciar");
        if (/(sube|subir|aumenta|up|increase|raise)/.test(f)) return act([{ type: "volume", mode: "up", value: n === null ? 10 : n }], "system", "Subir volumen " + (n === null ? 10 : n) + " %");
        if (/(baja|bajar|disminuye|down|decrease|lower)/.test(f)) return act([{ type: "volume", mode: "down", value: n === null ? 10 : n }], "system", "Bajar volumen " + (n === null ? 10 : n) + " %");
        if (n !== null) return act([{ type: "volume", mode: "set", value: n }], "system", "Volumen al " + n + " %");
        return fail("¿A qué volumen lo pongo?");
    }

    if (/ventana|window/.test(f) && /(pon|mueve|ajusta|coloca|move|snap|put|maximiza|maximize|centra|center)/.test(f)) {
        pos = null;
        if (/izquierda|left/.test(f)) pos = "left";
        else if (/derecha|right/.test(f)) pos = "right";
        else if (/arriba|top/.test(f)) pos = "top";
        else if (/abajo|bottom/.test(f)) pos = "bottom";
        else if (/maximiza|maximize/.test(f)) pos = "maximize";
        else if (/centro|centra|center/.test(f)) pos = "center";
        if (pos) return act([{ type: "snap", position: pos }], "windows", "Ventana: " + pos);
    }

    if (/^(bloquea|bloquear|lock)\b/.test(f) || /bloquea (la )?pantalla|lock (the )?screen/.test(f)) {
        return act([{ type: "lock" }], "system", "Bloquear pantalla");
    }

    if (/^(pausa|pausar|pause)\b/.test(f)) return act([{ type: "media", cmd: "pause" }], "system", "Pausar medios");
    if (/^(siguiente|next)\b/.test(f)) return act([{ type: "media", cmd: "next" }], "system", "Siguiente pista");
    if (/^(anterior|previous)\b/.test(f)) return act([{ type: "media", cmd: "previous" }], "system", "Pista anterior");
    if (/^(reproduce|play|reanuda|resume)\b/.test(f)) return act([{ type: "media", cmd: "toggle" }], "system", "Reproducir o pausar");

    // Órdenes del sistema: siempre piden confirmación.
    if (/^(apaga|apagar|apagate|apaga el (equipo|ordenador|pc)|shut ?down|power off)\b/.test(f)) {
        return act([{ type: "command", cmd: "systemctl poweroff", shell: false, wait: true }], "commands", "Apagar el equipo", { risk: "danger", confirm: true });
    }
    if (/^(reinicia|reiniciar|reboot|restart)\b/.test(f)) {
        return act([{ type: "command", cmd: "systemctl reboot", shell: false, wait: true }], "commands", "Reiniciar el equipo", { risk: "danger", confirm: true });
    }
    if ((m = /^(instala|instalar|install)\s+(\S+)$/i.exec(t))) {
        var pkg = m[2].toLowerCase();
        if (!/^[a-z0-9][a-z0-9@._+-]{0,80}$/.test(pkg)) return fail("El nombre del paquete no es válido.");
        return act([{ type: "command", cmd: "kitty -- sudo pacman -S " + pkg, shell: false, wait: false }], "commands",
            "Instalar «" + pkg + "» en una terminal", { risk: "danger", confirm: true });
    }
    if ((m = /^(ejecuta|ejecutar|run|execute)\s+(.+)$/i.exec(t))) {
        var cmd = m[2].trim();
        return act([{ type: "command", cmd: cmd, shell: false, wait: true }], "commands", "Ejecutar «" + cmd + "»", { risk: "danger", confirm: true });
    }

    if ((m = /^(notifica|avisa|notify)\s+(.+)$/i.exec(t))) {
        return act([{ type: "notify", title: "Asistente", body: m[2].trim(), urgency: "normal" }], "system", "Notificar: " + m[2].trim());
    }

    if ((m = /^(abre|abrir|abri|lanza|lanzar|inicia|iniciar|open|launch|start)\s+(.+)$/i.exec(t))) {
        var target = m[2].trim().replace(/^(el|la|los|las|the|a|an)\s+/i, "");
        var key = fold(target);
        if (DIRS[key]) return act([{ type: "openFile", path: DIRS[key] }], "apps", "Abrir " + DIRS[key]);
        if (/^(https?:\/\/|www\.)/i.test(target)) {
            var url = /^www\./i.test(target) ? "https://" + target : target;
            return act([{ type: "openUrl", url: url }], "apps", "Abrir " + url);
        }
        if (/^(~|\/)/.test(target)) return act([{ type: "openFile", path: target }], "apps", "Abrir " + target);
        return act([{ type: "openApp", app: target }], "apps", "Abrir " + target);
    }

    if (/^(hola|buenas|hello|hi|hey)\b/.test(f)) return ok("reply", { reply: "Hola. " + HELP });
    if (/^(ayuda|help|que puedes hacer|what can you do)/.test(f)) return ok("reply", { reply: HELP });

    return fail("No he entendido «" + t + "». Prueba con «abre firefox» o «pon el volumen al 40».");
}

// Decide si el plan se ejecuta, si pide confirmación y por qué no se puede.
function check(p, perms) {
    if (!p || !p.ok) return { allowed: false, needsConfirm: false, reason: p ? p.reply : "Orden no válida" };
    if (p.kind === "reply" || p.kind === "unknown") return { allowed: true, needsConfirm: false, reason: "" };
    var merged = Object.assign({}, DEFAULT_PERMISSIONS, perms || {});
    if (merged[p.category] !== true) {
        var cat = PERMISSION_CATEGORIES.filter(function (c) { return c.value === p.category; })[0];
        return { allowed: false, needsConfirm: false,
            reason: "Permiso desactivado: " + (cat ? cat.text.split(":")[0] : p.category) + ". Actívalo en Ajustes > Asistente." };
    }
    return { allowed: true, needsConfirm: p.confirm === true || p.risk === "danger", reason: "" };
}

// Respuesta de la API de DuckDuckGo (formato json). null si no hay nada útil.
function parseDdg(obj) {
    if (!obj || typeof obj !== "object") return null;
    var text = String(obj.AbstractText || "").trim();
    var url = String(obj.AbstractURL || "").trim();
    var title = String(obj.Heading || "").trim();
    if (text === "") {
        var topics = Array.isArray(obj.RelatedTopics) ? obj.RelatedTopics : [];
        var first = topics.filter(function (x) { return x && typeof x.Text === "string" && x.Text !== ""; })[0];
        if (!first) return null;
        return { title: "", text: first.Text, url: /^https?:\/\//.test(first.FirstURL || "") ? first.FirstURL : "" };
    }
    return { title: title, text: text, url: /^https?:\/\//.test(url) ? url : "" };
}

function ddgApiUrl(q) { return "https://api.duckduckgo.com/?q=" + encodeURIComponent(q) + "&format=json&no_html=1"; }
function webSearchUrl(q) { return "https://duckduckgo.com/?q=" + encodeURIComponent(q); }
