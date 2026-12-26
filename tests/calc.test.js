// Pruebas de services/calc.js. Uso: node tests/calc.test.js
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const src = fs.readFileSync(path.join(__dirname, "../shell/services/calc.js"), "utf8").replace(".pragma library", "");
const { evaluate, format } = new Function(src + "; return { evaluate, format };")();

assert.strictEqual(evaluate("2+2*3"), 8);
assert.strictEqual(format(evaluate("0.1+0.2")), "0.3");
assert.strictEqual(evaluate("1/0"), Infinity);
for (const bad of ["5", "2+", "e", "1e+"]) assert.strictEqual(evaluate(bad), null, bad);
// Un resultado en notación exponencial se puede seguir usando.
const big = format(evaluate("999999999999*999999999999"));
assert.ok(evaluate(big + "+1") > 9e23, big);
assert.strictEqual(format(evaluate("1/100000000000000")), "1e-14");
console.log("calc.js: ok");
