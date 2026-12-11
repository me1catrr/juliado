// Pruebas de la lógica pura de necesidad.js:
//   deno test --no-check --allow-read recursos/js/necesidad.test.mjs
import assert from "node:assert/strict";
import test from "node:test";

globalThis.__NEC_TEST__ = true;
await import("./necesidad.js");
const { plano, buscar, esReceta, puntuarTexto, palabrasDe } = globalThis.__NEC_EXPORTS__;

const indice = [
  { href: "j3/index.html#filtros", title: "Señales", section: "Filtros digitales", text: "notch de 50 Hz con DSP" },
  { href: "j3/sesiones/espectro.html", title: "El espectro de un EEG", section: "", text: "welch 50 Hz red" },
  { href: "j1/index.html", title: "Arrays", section: "", text: "matrices y vectores" },
  { href: "necesidades.html#receta-notch", title: "¿Cómo hago…?", section: "Quitar la red de 50 Hz", text: "notch filtfilt" },
  { href: "necesidades.html#receta-welch", title: "¿Cómo hago…?", section: "Estimar el espectro con Welch", text: "welch 50 Hz" },
];

test("plano quita tildes y mayúsculas", () => {
  assert.equal(plano("Señal ÁRBOL"), "senal arbol");
});

test("todas las palabras deben aparecer; primero recetas, luego sesiones", () => {
  const r = buscar(indice, "50 hz");
  assert.deepEqual(r.map((e) => e.href), [
    "necesidades.html#receta-notch", "necesidades.html#receta-welch",
    "j3/sesiones/espectro.html", "j3/index.html#filtros"]);
  // «notch» es sinónimo de «red» y «50»: salen también las demás, pero primero la receta exacta
  assert.equal(buscar(indice, "notch")[0].href, "necesidades.html#receta-notch");
  assert.deepEqual(buscar(indice, "matrices").map((e) => e.href), ["j1/index.html"]);
  assert.deepEqual(buscar(indice, "inexistente"), []);
  assert.deepEqual(buscar(indice, " "), []);
});

test("esReceta reconoce solo las recetas", () => {
  assert.equal(esReceta("necesidades.html#receta-notch"), true);
  assert.equal(esReceta("../necesidades.html#receta-notch"), true);
  assert.equal(esReceta("necesidades.html"), false);
});

test("palabras vacías, raíces y sinónimos", () => {
  assert.deepEqual(palabrasDe("¿Cómo hago más rápido el filtro?"), ["rapido", "filtro"]);
  // «filtrar» encuentra «filtro» por su raíz; «rápido» encuentra «rendimiento» por sinónimo
  assert.ok(puntuarTexto("Quitar la red con un filtro", "", ["filtrar"]) > 0);
  assert.ok(puntuarTexto("Medir el rendimiento de una función", "", ["rapido"]) > 0);
  // la coincidencia exacta en el título pesa más que la del texto
  assert.ok(puntuarTexto("Estimar el espectro", "", ["espectro"]) > puntuarTexto("Otra cosa", "el espectro", ["espectro"]));
  assert.equal(puntuarTexto("Leer un BrainVision", "eeg", ["dataframe"]), 0);
});

test("una receta con la palabra en el título va antes que otra que solo la menciona", () => {
  const idx = [
    { href: "necesidades.html#receta-welch", title: "¿Cómo hago…?", section: "Estimar el espectro con Welch", text: "filtro" },
    { href: "necesidades.html#receta-notch", title: "¿Cómo hago…?", section: "Quitar la red de 50 Hz", text: "filtro notch" },
  ];
  assert.equal(buscar(idx, "quitar la red")[0].href, "necesidades.html#receta-notch");
  assert.equal(buscar(idx, "interferencia de linea")[0].href, "necesidades.html#receta-notch");
});
