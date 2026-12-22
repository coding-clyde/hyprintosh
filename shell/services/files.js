.pragma library

const IMAGE = ["png", "jpg", "jpeg", "webp", "bmp", "gif", "svg", "avif", "tiff"];
const VIDEO = ["mp4", "mkv", "webm", "mov", "avi", "m4v", "ogv"];
const TEXT = ["txt", "md", "log", "json", "yaml", "yml", "toml", "conf", "ini", "sh", "py", "js", "qml", "lua", "c", "cpp", "h", "rs", "go", "css", "html", "xml", "csv"];
const DOC = ["docx", "odt", "doc", "rtf", "pptx", "odp", "xlsx", "ods"];

function kind(name, isDir) {
    if (isDir) return "dir";
    const i = name.lastIndexOf(".");
    const s = i > 0 ? name.slice(i + 1).toLowerCase() : "";
    if (IMAGE.includes(s)) return "image";
    if (VIDEO.includes(s)) return "video";
    if (s === "pdf") return "pdf";
    if (DOC.includes(s)) return "doc";
    if (TEXT.includes(s)) return "text";
    return "other";
}

// Texto de la columna «Clase» del Finder.
function kindLabel(name, k) {
    if (k === "dir") return "Carpeta";
    const i = name.lastIndexOf(".");
    const ext = i > 0 ? name.slice(i + 1).toUpperCase() : "";
    const t = { image: "Imagen", video: "Vídeo", pdf: "Documento", doc: "Documento", text: "Texto" }[k];
    if (!ext) return t || "Documento";
    return t ? t + " " + ext : "Archivo " + ext;
}

function iconFor(k) {
    return { dir: "folder", image: "image-x-generic", video: "video-x-generic", pdf: "application-pdf",
             doc: "x-office-document", text: "text-x-generic", other: "text-x-generic" }[k] || "text-x-generic";
}

function humanSize(n) {
    if (n < 1024) return n + " B";
    const u = ["KB", "MB", "GB", "TB"];
    let i = -1;
    do { n /= 1024; i++; } while (n >= 1024 && i < u.length - 1);
    return n.toFixed(n < 10 ? 1 : 0) + " " + u[i];
}

function baseName(p) { return p.slice(p.lastIndexOf("/") + 1) }
function dirName(p) { const i = p.lastIndexOf("/"); return i <= 0 ? "/" : p.slice(0, i) }
function toUrl(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/") }
function fromUrl(u) { return decodeURIComponent(String(u).replace(/^file:\/\//, "")) }

// Nombre libre dentro de `taken` ("carpeta", "carpeta 2"...)
function freeName(base, taken) {
    let name = base, n = 2;
    while (taken.includes(name)) name = base + " " + n++;
    return name;
}
