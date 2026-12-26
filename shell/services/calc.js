.pragma library

// Calculadora sin eval: números, + - * / ^ %, paréntesis y signo. Devuelve null si no es una operación.
function evaluate(src) {
    // La «e» solo se admite como exponente (1e+23): es lo que devuelve un resultado muy grande.
    if (!/^[\d\s+\-*/^%().,e]+$/.test(src) || !/[+*/^%]|\d\s*-/.test(src))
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
        const m = /^(\d+(\.\d*)?|\.\d+)(e[+\-]?\d+)?/.exec(s.slice(i));
        if (!m) throw 0;
        i += m[0].length;
        return parseFloat(m[0]);
    }

    try {
        const v = expr();
        // Infinity/NaN se devuelven tal cual: la calculadora muestra «No definido».
        return i === s.length ? v : null;
    } catch (e) {
        return null;
    }
}

// 12 cifras significativas: quita el ruido del coma flotante (0.1+0.2) sin convertir en 0 lo muy pequeño.
function format(v) {
    return String(Number(v.toPrecision(12)));
}
