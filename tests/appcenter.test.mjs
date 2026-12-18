// Pruebas de shell/services/appcenter.js con muestras con el formato real de pacman, AUR y flatpak.
// Este contenedor no tiene pacman ni flatpak: las muestras están escritas según su salida documentada.
// Ejecutar: node --test tests/appcenter.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "../shell/services/appcenter.js"), "utf8");
const names = [...src.matchAll(/^function (\w+)\(/gm)].map((m) => m[1])
    .concat([...src.matchAll(/^var (\w+) =/gm)].map((m) => m[1]));
const A = new Function(src.replace(".pragma library", "") + "\nreturn {" + names.join(",") + "};")();

// ---------- muestras ----------

// pacman -Ss (salida real: cabecera "repo/nombre versión [installed]" y descripción con 4 espacios)
const PACMAN_SS = [
    "core/linux 6.18.1.arch1-1 [installed]",
    "    The Linux kernel and modules",
    "extra/firefox 146.0-1 [installed: 145.0-1]",
    "    Standalone web browser from mozilla.org",
    "extra/htop 3.4.1-1",
    "    Interactive process viewer",
    "aur/spotify 1.2.84.404-1 (+1234 3.45)",
    "    Spotify music streaming client",
    ""
].join("\n");

const PACMAN_QE = "linux 6.18.1.arch1-1\nfirefox 146.0-1\nkitty 0.46.0-1\n";
const PACMAN_QU = "firefox 146.0-1 -> 146.0.1-1\nlinux 6.18.1.arch1-1 -> 6.18.2.arch1-1 [ignored]\n";
const HELPER_QUA = "spotify 1.2.84.404-1 -> 1.2.85.100-1\n";

// flatpak search con --columns (TSV; flatpak puede imprimir cabecera)
const FP_SEARCH = [
    "Application ID\tName\tDescription\tVersion\tBranch\tRemotes",
    "org.gnome.Calculator\tCalculadora\tCalculadora de GNOME\t49.1\tstable\tflathub",
    "org.gnome.Calculator\tCalculadora\tCalculadora de GNOME\t49.1\tstable\tflathub",
    "org.mozilla.firefox\tFirefox\tNavegador web\t146.0\tstable\tflathub",
    ""
].join("\n");

// flatpak list --app --columns=application,name,version,branch,origin,installation
const FP_LIST = [
    "org.gnome.Calculator\tCalculadora\t49.1\tstable\tflathub\tuser",
    "org.mozilla.firefox\tFirefox\t146.0\tstable\tflathub\tsystem",
    ""
].join("\n");

// flatpak remote-ls --updates --columns=application,name,version,branch,origin
const FP_UPDATES = "org.gnome.Calculator\tCalculadora\t49.2\tstable\tflathub\n";

// ---------- detección ----------

test("detección: helper preferido paru, luego yay, y los programas presentes", () => {
    const d = A.parseDetect("pacman\nflatpak\nparu\nkitty\npkexec\n");
    assert.equal(d.pacman, true);
    assert.equal(d.flatpak, true);
    assert.equal(d.helper, "paru");
    assert.equal(d.kitty, true);
    assert.equal(d.checkupdates, false);
    assert.equal(A.parseDetect("yay\n").helper, "yay");
    const none = A.parseDetect("");
    assert.equal(none.pacman, false);
    assert.equal(none.helper, "");
});

test("detección: el argv de detección es fijo, sin texto del usuario", () => {
    const a = A.detectArgv();
    assert.equal(a[0], "sh");
    assert.equal(a.length, 3);
    assert.ok(!a[2].includes("$1") && !a[2].includes("${"), "sin parámetros externos");
});

// ---------- analizadores pacman ----------

test("pacman -Ss: nombre, versión, instalado, versión instalada y descripción", () => {
    const r = A.parsePacmanSearch(PACMAN_SS);
    assert.equal(r.length, 4);
    const linux = r[0];
    assert.equal(linux.name, "linux");
    assert.equal(linux.repo, "core");
    assert.equal(linux.version, "6.18.1.arch1-1");
    assert.equal(linux.installed, true);
    assert.equal(linux.installedVersion, "6.18.1.arch1-1");
    assert.equal(linux.description, "The Linux kernel and modules");
    const ff = r[1];
    assert.equal(ff.installed, true);
    assert.equal(ff.installedVersion, "145.0-1", "[installed: X] da la versión instalada, distinta de la disponible");
    assert.equal(ff.version, "146.0-1");
    assert.equal(r[2].installed, false);
    assert.equal(r[2].installedVersion, "");
});

test("pacman -Ss: las de AUR llevan (+votos popularidad) y se marcan como aur", () => {
    const spotify = A.parsePacmanSearch(PACMAN_SS)[3];
    assert.equal(spotify.source, "aur");
    assert.equal(spotify.name, "spotify");
    assert.equal(spotify.version, "1.2.84.404-1", "los votos entre paréntesis no forman parte de la versión");
    assert.equal(spotify.description, "Spotify music streaming client");
});

test("pacman -Ss: sin resultados o salida vacía", () => {
    assert.deepEqual(A.parsePacmanSearch(""), []);
    assert.deepEqual(A.parsePacmanSearch("\n\n"), []);
});

test("pacman -Qe: instalados explícitamente", () => {
    const r = A.parsePacmanExplicit(PACMAN_QE);
    assert.deepEqual(r.map((x) => x.name), ["linux", "firefox", "kitty"]);
    assert.equal(r[1].version, "146.0-1");
});

test("actualizaciones de pacman / checkupdates: antigua -> nueva, también con [ignored]", () => {
    const r = A.parsePacmanUpdates(PACMAN_QU);
    assert.equal(r.length, 2);
    assert.deepEqual([r[0].name, r[0].from, r[0].version], ["firefox", "146.0-1", "146.0.1-1"]);
    assert.equal(r[1].name, "linux");
    assert.equal(r[1].version, "6.18.2.arch1-1");
});

test("actualizaciones de AUR (yay/paru -Qua) se marcan como aur", () => {
    const r = A.parsePacmanUpdates(HELPER_QUA, "aur");
    assert.equal(r[0].source, "aur");
    assert.equal(r[0].version, "1.2.85.100-1");
});

// ---------- analizadores flatpak ----------

test("flatpak search: quita la cabecera, deduplica y toma el remoto", () => {
    const r = A.parseFlatpakSearch(FP_SEARCH);
    assert.equal(r.length, 2);
    assert.equal(r[0].id, "org.gnome.Calculator");
    assert.equal(r[0].name, "Calculadora");
    assert.equal(r[0].remote, "flathub");
    assert.equal(r[0].source, "flatpak");
    assert.equal(r[1].version, "146.0");
});

test("flatpak list: id, versión, origen e instalación (user/system)", () => {
    const r = A.parseFlatpakList(FP_LIST);
    assert.equal(r.length, 2);
    assert.equal(r[0].id, "org.gnome.Calculator");
    assert.equal(r[0].installation, "user");
    assert.equal(r[1].installation, "system");
    assert.equal(r[1].installed, true);
});

test("flatpak list sin cabecera también se entiende", () => {
    const r = A.parseFlatpakList("org.x.App\tApp\t1.0\tstable\tflathub\tuser");
    assert.equal(r[0].id, "org.x.App");
});

test("flatpak remote-ls --updates: se une con la instalación de la lista de instaladas", () => {
    const up = A.attachFlatpakScope(A.parseFlatpakUpdates(FP_UPDATES), A.parseFlatpakList(FP_LIST));
    assert.equal(up[0].installation, "user");
    assert.equal(up[0].from, "49.1");
    assert.equal(up[0].version, "49.2");
});

test("marcar como instaladas las búsquedas de flatpak", () => {
    const found = A.parseFlatpakSearch(FP_SEARCH);
    A.markFlatpakInstalled(found, A.parseFlatpakList(FP_LIST));
    assert.equal(found[0].installed, true);
    assert.equal(found[0].installation, "user");
    assert.equal(found[1].id, "org.mozilla.firefox");
    assert.equal(found[1].installed, true, "firefox está instalada (a nivel de sistema)");
    assert.equal(found[1].installation, "system");
    const notInstalled = A.markFlatpakInstalled([{ id: "org.x.Y", installed: false }], A.parseFlatpakList(FP_LIST));
    assert.equal(notInstalled[0].installed, false);
});

// ---------- validación ----------

test("validación: consultas, paquetes, ids de flatpak y remotos", () => {
    assert.equal(A.validQuery("firefox"), "firefox");
    assert.equal(A.validQuery("  libre office  "), "libre office");
    assert.equal(A.validQuery("-Syu"), null, "no puede parecer una opción");
    assert.equal(A.validQuery("a"), null);
    assert.equal(A.validQuery("x; rm -rf ~"), null);
    assert.equal(A.validQuery("$(reboot)"), null);
    assert.equal(A.validPkg("firefox"), "firefox");
    assert.equal(A.validPkg("ttf-MS-Fonts"), "ttf-MS-Fonts");
    assert.equal(A.validPkg("-x"), null);
    assert.equal(A.validPkg("a b"), null);
    assert.equal(A.validPkg("a;reboot"), null);
    assert.equal(A.validAppId("org.gnome.Calculator"), "org.gnome.Calculator");
    assert.equal(A.validAppId("firefox"), null);
    assert.equal(A.validAppId("org.gnome.Calc; rm -rf /"), null);
    assert.equal(A.validRemote("flathub"), "flathub");
    assert.equal(A.validRemote("flathub;x"), null);
});

// ---------- argv ----------

test("argv de búsqueda y listados: sin pkexec ni shell", () => {
    assert.deepEqual(A.pacmanSearchArgv("firefox"), ["pacman", "-Ss", "firefox"]);
    assert.equal(A.pacmanSearchArgv("-Syu"), null);
    assert.deepEqual(A.helperSearchArgv("paru", "spotify"), ["paru", "-Ssa", "spotify"]);
    assert.equal(A.helperSearchArgv("", "spotify"), null);
    assert.equal(A.flatpakSearchArgv("calc")[0], "flatpak");
    assert.deepEqual(A.pacmanUpdatesArgv(true), ["checkupdates"]);
    assert.deepEqual(A.pacmanUpdatesArgv(false), ["pacman", "-Qu"]);
});

test("instalar con pacman: pkexec, --needed y el nombre como argumento", () => {
    assert.deepEqual(A.pacmanInstallArgv("firefox"), ["pkexec", "pacman", "-S", "--needed", "--noconfirm", "firefox"]);
    assert.equal(A.pacmanInstallArgv("firefox;reboot"), null);
    assert.equal(A.pacmanInstallArgv("$(id)"), null);
});

test("AUR: siempre en terminal con --hold", () => {
    assert.deepEqual(A.helperInstallArgv("kitty", "paru", "spotify"),
        ["kitty", "--hold", "-e", "paru", "-S", "--needed", "spotify"]);
    assert.equal(A.helperInstallArgv("kitty", "paru", "x y"), null);
});

test("desinstalar con pacman: vista previa con --print antes de quitar, sin privilegios", () => {
    const prev = A.pacmanRemovePreviewArgv("firefox");
    assert.deepEqual(prev, ["pacman", "-Rns", "--print", "firefox"]);
    assert.ok(!prev.includes("pkexec"));
    assert.deepEqual(A.pacmanRemoveArgv("firefox"), ["pkexec", "pacman", "-Rns", "--noconfirm", "firefox"]);
    assert.equal(A.pacmanRemoveArgv("firefox; ls"), null);
});

test("actualizar todo con pacman: terminal con sudo, no por paquete", () => {
    assert.deepEqual(A.pacmanUpgradeAllArgv("kitty"), ["kitty", "--hold", "-e", "sudo", "pacman", "-Syu"]);
    assert.equal(A.pacmanUpgradeAllArgv(""), null);
});

test("actualizar todo lo de AUR: terminal con el helper", () => {
    assert.deepEqual(A.helperUpgradeAllArgv("kitty", "yay"), ["kitty", "--hold", "-e", "yay", "-Sua"]);
    assert.equal(A.helperUpgradeAllArgv("kitty", ""), null);
});

test("flatpak: usuario sin privilegios; sistema con pkexec", () => {
    assert.deepEqual(A.flatpakInstallArgv("flathub", "org.gnome.Calculator"),
        ["flatpak", "install", "--user", "-y", "--noninteractive", "flathub", "org.gnome.Calculator"]);
    assert.deepEqual(A.flatpakUpdateArgv("org.gnome.Calculator", "user"),
        ["flatpak", "update", "--user", "-y", "--noninteractive", "org.gnome.Calculator"]);
    assert.equal(A.flatpakUpdateArgv("org.gnome.Calculator", "system")[0], "pkexec");
    assert.deepEqual(A.flatpakRemoveArgv("org.gnome.Calculator", "user"),
        ["flatpak", "uninstall", "--user", "-y", "--noninteractive", "org.gnome.Calculator"]);
    assert.equal(A.flatpakRemoveArgv("org.gnome.Calculator", "system")[0], "pkexec");
    assert.equal(A.flatpakRemoveArgv("org.gnome.Calc; ls", "user"), null);
});

test("ningún argv de acción usa sh -c con texto del usuario", () => {
    const evil = "x;reboot $(id) `id`";
    const all = [
        A.pacmanSearchArgv(evil), A.helperSearchArgv("paru", evil), A.flatpakSearchArgv(evil),
        A.pacmanInstallArgv(evil), A.helperInstallArgv("kitty", "paru", evil), A.pacmanRemovePreviewArgv(evil),
        A.pacmanRemoveArgv(evil), A.flatpakInstallArgv("flathub", evil), A.flatpakUpdateArgv(evil, "user"),
        A.flatpakRemoveArgv(evil, "system")
    ];
    all.forEach(function (a) {
        assert.equal(a, null, "entrada hostil rechazada: " + JSON.stringify(a));
    });
});

// ---------- utilidades ----------

test("merge: sin duplicados por fuente+id y orden pacman, flatpak, aur", () => {
    const m = A.merge([
        A.parseFlatpakSearch(FP_SEARCH),
        A.parsePacmanSearch(PACMAN_SS),
        A.parsePacmanSearch(PACMAN_SS)
    ]);
    assert.equal(m.filter((e) => e.source === "pacman").length, 3, "sin duplicados de pacman");
    assert.equal(m[0].source, "pacman");
    assert.equal(m[m.length - 1].source, "aur");
    const flat = m.filter((e) => e.source === "flatpak");
    assert.deepEqual(flat.map((e) => e.id), ["org.gnome.Calculator", "org.mozilla.firefox"]);
});

test("vista previa de desinstalación: una línea por paquete", () => {
    assert.deepEqual(A.previewLines("firefox\nnvidia-utils\n\n"), ["firefox", "nvidia-utils"]);
    assert.deepEqual(A.previewLines(""), []);
});

test("ordenar por nombre sin modificar la lista original", () => {
    const l = [{ name: "b" }, { name: "a" }];
    assert.deepEqual(A.sortByName(l).map((e) => e.name), ["a", "b"]);
    assert.deepEqual(l.map((e) => e.name), ["b", "a"]);
});
