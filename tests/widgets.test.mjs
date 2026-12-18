// Pruebas de los tipos de widget (shell/modules/widgets/widgetTypes.js). Ejecutar: node --test tests/
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, "..", "shell", "modules", "widgets", "widgetTypes.js"), "utf8").replace(".pragma library", "");
const W = new Function(src + "\nreturn { TYPES, SCALES, OPACITIES, typeIds, isType, nearest, newInstance, sanitize, patched, newId };")();
const NOW = new Date(2026, 11, 18, 8, 0);

test("hay seis tipos nuevos y cada uno tiene ficha y archivo QML", () => {
    assert.deepEqual(W.typeIds().sort(), ["agenda", "bateria", "nota", "recordatorios", "reloj", "rendimiento"]);
    for (const id of W.typeIds()) {
        const t = W.TYPES[id];
        assert.ok(t.label.length > 0 && t.file.endsWith(".qml") && t.w > 0 && t.h > 0, id);
        assert.ok(fs.existsSync(path.join(here, "..", "shell", "modules", "widgets", t.file)), "falta " + t.file);
    }
});

test("isType rechaza nombres de widgets originales y basura", () => {
    assert.equal(W.isType("clock"), false);
    assert.equal(W.isType("__proto__"), false);
    assert.equal(W.isType("constructor"), false);
    assert.equal(W.isType(42), false);
    assert.equal(W.isType("nota"), true);
});

test("nearest elige el valor permitido más cercano", () => {
    assert.equal(W.nearest("1.3", W.SCALES, 1), 1.25);
    assert.equal(W.nearest(99, W.SCALES, 1), 1.5);
    assert.equal(W.nearest("x", W.SCALES, 1), 1);
    assert.equal(W.nearest(0.5, W.OPACITIES, 0.9), 0.4);
});

test("newInstance crea una instancia válida y en cascada", () => {
    const a = W.newInstance("reloj", NOW, 0, 0.5);
    const b = W.newInstance("nota", NOW, 1, 0.7);
    assert.equal(a.style, "digital");
    assert.equal(b.style, "");
    assert.notEqual(a.x, b.x);
    assert.notEqual(a.id, b.id);
    assert.match(a.id, /^[A-Za-z0-9_-]{1,40}$/);
});

test("sanitize descarta tipos desconocidos, ids repetidos y valores fuera de rango", () => {
    const out = W.sanitize([
        null, "x", { type: "clock" }, { type: "reloj", id: "bad id!" },
        { type: "nota", id: "dup", x: -50, y: 1e9, scale: 3, opacity: 0.01, text: "hola" },
        { type: "nota", id: "dup" },
        { type: "reloj", id: "r1", style: "inventado" },
        { type: "reloj", id: "r2", style: "minimal", scale: "1.25", opacity: "0.7" }
    ]);
    // Válidas: id inválido (regenerado), dup, dup repetido (regenerado), r1, r2.
    assert.equal(out.length, 5);
    assert.match(out[0].id, /^[A-Za-z0-9_-]{1,40}$/);
    assert.equal(out[1].id, "dup");
    assert.equal(out[1].x, 0);
    assert.equal(out[1].y, 10000);
    assert.equal(out[1].scale, 1.5);
    assert.equal(out[1].opacity, 0.4);
    assert.equal(out[1].text, "hola");
    assert.notEqual(out[2].id, "dup");
    assert.equal(out[3].style, "digital");
    assert.equal(out[4].style, "minimal");
    assert.equal(out[4].scale, 1.25);
    assert.equal(out[4].opacity, 0.7);
});

test("sanitize respeta el texto máximo y no acepta listas no válidas", () => {
    assert.equal(W.sanitize("no")?.length ?? 0, 0);
    const [n] = W.sanitize([{ type: "nota", text: "x".repeat(9000) }]);
    assert.equal(n.text.length, 5000);
});

test("sanitize limita el número de instancias", () => {
    const many = Array.from({ length: 80 }, (_, i) => ({ type: "nota", id: "n" + i }));
    assert.equal(W.sanitize(many).length, 30);
});

test("patched aplica solo cambios válidos", () => {
    const base = W.sanitize([{ type: "reloj", id: "p" }])[0];
    const p = W.patched(base, { scale: 1.25, opacity: 0.4, style: "fecha", x: 12.6, y: -4 });
    assert.equal(p.scale, 1.25);
    assert.equal(p.opacity, 0.4);
    assert.equal(p.style, "fecha");
    assert.equal(p.x, 13);
    assert.equal(p.y, 0);
    const q = W.patched(base, { style: "no-existe", scale: "huge", text: "ignorado en reloj?" });
    assert.equal(q.style, base.style);
    assert.equal(q.scale, base.scale);
    assert.equal(base.scale, 1, "la instancia original no se modifica");
});
