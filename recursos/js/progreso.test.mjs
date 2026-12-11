// Pruebas de la lógica pura de progreso.js. Ejecutar con:
//   deno test --no-check --allow-read recursos/js/progreso.test.mjs
import assert from "node:assert/strict";
import test from "node:test";

globalThis.__PROG_TEST__ = true;
await import("./progreso.js");
const { normalizar, siguienteSesion, fechaCorta, hoyISO, PREFIJO } = globalThis.__PROG_EXPORTS__;

test("el prefijo de las claves es juliado:v1:sesion:", () => {
  assert.equal(PREFIJO, "juliado:v1:sesion:");
});

test("normalizar admite JSON, texto suelto y ausencia", () => {
  assert.deepEqual(normalizar(null), { estado: "pendiente", fecha: null });
  assert.deepEqual(normalizar('{"estado":"comprendida","fecha":"2026-12-11"}'), { estado: "comprendida", fecha: "2026-12-11" });
  assert.deepEqual(normalizar("estudiada"), { estado: "estudiada", fecha: null });
  assert.deepEqual(normalizar('{"estado":"rara"}'), { estado: "pendiente", fecha: null });
});

test("siguienteSesion: primero lo pendiente, después lo no comprendido", () => {
  const ids = ["J1.5.1", "J2.2.1", "J3.8.1"];
  assert.equal(siguienteSesion(ids, {}), "J1.5.1");
  assert.equal(siguienteSesion(ids, { "J1.5.1": "estudiada" }), "J2.2.1");
  assert.equal(siguienteSesion(ids, { "J1.5.1": "comprendida", "J2.2.1": "estudiada", "J3.8.1": "estudiada" }), "J2.2.1");
  assert.equal(siguienteSesion(ids, { "J1.5.1": "comprendida", "J2.2.1": "comprendida", "J3.8.1": "comprendida" }), null);
});

test("fechas", () => {
  assert.equal(fechaCorta("2026-12-11"), "11-12-2026");
  assert.equal(fechaCorta(null), "");
  assert.equal(hoyISO(new Date(2026, 0, 5)), "2026-01-05");
});
