// Pruebas de la lógica pura de j4-arbol.js. Ejecutar con:
//   deno test --no-check --allow-read recursos/js/j4-arbol.test.mjs
import assert from "node:assert/strict";
import test from "node:test";

globalThis.__J4_TEST__ = true;
await import("./j4-arbol.js");
const { parseCSV, leerProgreso, indexar, alcanzables, resumir, buscar } = globalThis.__J4_EXPORTS__;

const nodo = (nombre, unidad, llama = [], relevancia = "computacional") => ({
  id: "nucleo::" + nombre, nombre, ambito: "nucleo", unidad, relevancia,
  llama: llama.map((x) => "nucleo::" + x), metodos: [{}],
});
const ARBOL = {
  unidades: [
    { id: "J4.1", titulo: "Uno", preparada: true, julia: ["REPL"], eeg: ["EEG"], requiere: [] },
    { id: "J4.2", titulo: "Dos", preparada: false, julia: ["CSV"], eeg: [], requiere: ["J4.1"] },
  ],
  entradas: [{ script: "scripts/a.jl", llama: ["nucleo::tronco"] }],
  nodos: [
    nodo("tronco", "J4.1", ["carga", "filtra"]),
    nodo("carga", "J4.1", ["lee"], "científica"),
    nodo("filtra", "J4.2", ["lee", "filtra"]),   // recursiva
    nodo("lee", "J4.2"),
    nodo("suelta", "J4.2"),
  ],
};

test("parseCSV lee cabeceras, comillas y comentarios", () => {
  const filas = parseCSV('# mi progreso\nid,estado,nota\nJ4.1,estudiada,"hecha, con dudas"\n\nlee, en curso ,\n');
  assert.deepEqual(filas, [
    { id: "J4.1", estado: "estudiada", nota: "hecha, con dudas" },
    { id: "lee", estado: "en curso", nota: "" },
  ]);
  assert.deepEqual(parseCSV(""), []);
});

test("leerProgreso ignora los estados vacíos o desconocidos", () => {
  const p = leerProgreso(parseCSV("id,estado\nJ4.1,Estudiada\nJ4.2,\nJ4.3,casi\nlee,en-curso\n"));
  assert.deepEqual([...p], [["J4.1", "estudiada"], ["lee", "en curso"]]);
});

test("indexar invierte las llamadas", () => {
  const idx = indexar(ARBOL);
  assert.deepEqual(idx.llamadores.get("nucleo::lee").sort(), ["nucleo::carga", "nucleo::filtra"]);
  assert.deepEqual(idx.desdeScript.get("nucleo::tronco"), ["scripts/a.jl"]);
  assert.equal(idx.llamadores.has("nucleo::suelta"), false);
});

test("alcanzables sigue las llamadas y no se pierde en los ciclos", () => {
  const dentro = alcanzables(ARBOL, indexar(ARBOL));
  assert.deepEqual([...dentro].sort(), ["nucleo::carga", "nucleo::filtra", "nucleo::lee", "nucleo::tronco"]);
});

test("el progreso solo avanza con lo que dice progreso.csv", () => {
  const vacio = resumir(ARBOL, new Map());
  assert.equal(vacio.unidadesEstudiadas, 0);
  assert.equal(vacio.rutinasEstudiadas, 0);
  assert.equal(vacio.unidadesPreparadas, 1);
  assert.equal(vacio.siguiente.id, "J4.1");

  const r = resumir(ARBOL, new Map([["J4.1", "estudiada"], ["lee", "estudiada"]]));
  assert.equal(r.unidadesEstudiadas, 1);
  assert.equal(r.rutinasEstudiadas, 3);            // tronco y carga (por su unidad) y lee
  assert.equal(r.siguiente.id, "J4.2");
  assert.equal(r.unidades[0].cientificas, 1);
  assert.equal(resumir(ARBOL, new Map([["J4.1", "estudiada"], ["J4.2", "estudiada"]])).siguiente, null);
});

test("buscar pone primero la coincidencia exacta", () => {
  assert.deepEqual(buscar(ARBOL, "LEE").map((n) => n.nombre), ["lee"]);
  assert.deepEqual(buscar(ARBOL, "a").map((n) => n.nombre), ["carga", "filtra", "suelta"]);
  assert.deepEqual(buscar(ARBOL, "  "), []);
});
