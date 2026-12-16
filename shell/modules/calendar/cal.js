.pragma library

// Cuadrícula de un mes con la semana empezando en lunes: 6 filas de 7 días.
// Devuelve [{ d: Date, day: número, inMonth: bool }].
function monthGrid(year, month) {
    const first = new Date(year, month, 1);
    const offset = (first.getDay() + 6) % 7;   // lunes = 0
    const out = [];
    for (let i = 0; i < 42; i++) {
        const d = new Date(year, month, 1 - offset + i);
        out.push({ d: d, day: d.getDate(), inMonth: d.getMonth() === month });
    }
    return out;
}

function sameDay(a, b) {
    return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}
