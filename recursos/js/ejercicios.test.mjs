// Pruebas de la lógica pura de ejercicios.js. Ejecutar con:
//   deno test --no-check --allow-read recursos/js/ejercicios.test.mjs
import assert from "node:assert/strict";
import test from "node:test";

globalThis.__EJ_TEST__ = true;
await import("./ejercicios.js");
const { parseNumero, parseTolerancia, comprobarNumerico, normalizaVF, mismasOpciones, letrasElegidas, migrarClaves } = globalThis.__EJ_EXPORTS__;

test("parseNumero acepta formatos españoles e ingleses", () => {
  const casos = [
    ["0,0307", 0.0307], ["0.0307", 0.0307], ["3.07e-2", 0.0307], ["3,07e-2", 0.0307],
    ["3,07·10^-2", 0.0307], ["3.07x10^-2", 0.0307], ["3,07×10-2", 0.0307],
    ["30,7 mm", 30.7], ["-0,021933", -0.021933], ["−0,5", -0.5], ["1.234,5", 1234.5], [" 20 ", 20], ["+2", 2],
  ];
  for (const [t, v] of casos) assert.ok(Math.abs(parseNumero(t) - v) < 1e-12, `${t} → ${parseNumero(t)} ≠ ${v}`);
  for (const t of ["", "abc", null, undefined, "—"]) assert.ok(Number.isNaN(parseNumero(t)), String(t));
});

test("tolerancias relativa y absoluta", () => {
  assert.deepEqual(parseTolerancia("1%"), { tipo: "rel", valor: 0.01 });
  assert.deepEqual(parseTolerancia("0.002"), { tipo: "abs", valor: 0.002 });
  assert.deepEqual(parseTolerancia("abs:0.5"), { tipo: "abs", valor: 0.5 });
  assert.deepEqual(parseTolerancia(""), { tipo: "rel", valor: 0.01 });
});

test("comprobarNumerico", () => {
  assert.equal(comprobarNumerico("0,2", 0.2, "1%").ok, true);
  assert.equal(comprobarNumerico("0,201", 0.2, "1%").ok, true);
  assert.equal(comprobarNumerico("0,205", 0.2, "1%").ok, false);
  assert.equal(comprobarNumerico("19,596", "19.5959", "0.5%").ok, true);
  assert.equal(comprobarNumerico("0,0001", 0, "abs:0.001").ok, true);
  assert.equal(comprobarNumerico("hola", 1, "1%").invalida, true);
  assert.equal(comprobarNumerico("-0,0219", -0.021933, "1%").ok, true);
});

test("verdadero/falso y opción múltiple", () => {
  assert.equal(normalizaVF("V"), "verdadero");
  assert.equal(normalizaVF("Falso"), "falso");
  assert.equal(normalizaVF("sí"), "verdadero");
  assert.equal(mismasOpciones("c,a", "a, c"), true);
  assert.equal(mismasOpciones("a", "a,c"), false);
});

test("letras elegidas para la retroalimentación por opción", () => {
  assert.deepEqual(letrasElegidas("c, a"), ["c", "a"]);
  assert.deepEqual(letrasElegidas("B;b"), ["b"]);
  assert.deepEqual(letrasElegidas(null), []);
});

/** Almacén en memoria con la interfaz de localStorage. */
function almacenFalso(inicial = {}) {
  const m = new Map(Object.entries(inicial));
  return {
    get length() { return m.size; },
    key: (i) => Array.from(m.keys())[i] ?? null,
    getItem: (k) => (m.has(k) ? m.get(k) : null),
    setItem: (k, v) => m.set(k, String(v)),
    removeItem: (k) => m.delete(k),
    _mapa: m,
  };
}

test("migra en silencio las claves resonancia:ej: a juliado:v1:ej:", () => {
  const a = almacenFalso({
    "resonancia:ej:/j1/index.html:j1-5-1-tam": '{"r":"24000"}',
    "resonancia:ej:/j1/index.html:j1-5-2-alias": '{"r":"falso"}',
    "juliado:v1:ej:/j1/index.html:j1-5-2-alias": '{"r":"verdadero"}',
    "juliado:v1:sesion:J1.5.1": "estudiada",
  });
  assert.equal(migrarClaves(a), 1);
  assert.equal(a.getItem("juliado:v1:ej:/j1/index.html:j1-5-1-tam"), '{"r":"24000"}');
  // No pisa una respuesta nueva que ya existía.
  assert.equal(a.getItem("juliado:v1:ej:/j1/index.html:j1-5-2-alias"), '{"r":"verdadero"}');
  assert.equal(Array.from(a._mapa.keys()).filter((k) => k.startsWith("resonancia:")).length, 0);
  assert.equal(a.getItem("juliado:v1:sesion:J1.5.1"), "estudiada");
  assert.equal(migrarClaves(a), 0);   // idempotente
});
