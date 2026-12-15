.pragma library

// Calculadora sin eval: números, + - * / ^ %, paréntesis y signo. Devuelve null si no es una operación.
function evaluate(src) {
    if (!/^[\d\s+\-*/^%().,]+$/.test(src) || !/[+*/^%]|\d\s*-/.test(src))
        return null;

    const s = src.replace(/,/g, ".").replace(/\s+/g, "");
    let i = 0;

    function expr() {
        let v = term();
        while (s[i] === "+" || s[i] === "-") {
            const op = s[i++];
            const r = term();
            v = op === "+" ? v + r : v - r;
        }
        return v;
    }
    function term() {
        let v = power();
        while (s[i] === "*" || s[i] === "/") {
            const op = s[i++];
            const r = power();
            v = op === "*" ? v * r : v / r;
        }
        return v;
    }
    function power() {
        const b = unary();
        if (s[i] === "^") {
            i++;
            return Math.pow(b, power());
        }
        return b;
    }
    function unary() {
        if (s[i] === "-") { i++; return -unary(); }
        if (s[i] === "+") { i++; return unary(); }
        let v = atom();
        while (s[i] === "%") { i++; v /= 100; }
        return v;
    }
    function atom() {
        if (s[i] === "(") {
            i++;
            const v = expr();
            if (s[i] !== ")") throw 0;
            i++;
            return v;
        }
        const m = /^(\d+(\.\d*)?|\.\d+)/.exec(s.slice(i));
        if (!m) throw 0;
        i += m[0].length;
        return parseFloat(m[0]);
    }

    try {
        const v = expr();
        return i === s.length && isFinite(v) ? v : null;
    } catch (e) {
        return null;
    }
}
