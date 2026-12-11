/* =============================================================================
 * necesidad.js: buscador «Resolver una necesidad» de la portada.
 *
 * Busca en el índice que Quarto genera para su propio buscador (search.json), así
 * que encuentra sesiones, píldoras y secciones de todas las unidades sin mantener
 * otra lista. Prioriza las recetas («¿Cómo hago…?», necesidades.html), luego las
 * sesiones, y dentro de cada una los títulos. Sin JavaScript, el formulario abre la
 * página de recetas filtrada.
 * ========================================================================== */
(function () {
  "use strict";

  /** Texto sin tildes y en minúsculas, para comparar. */
  const esReceta = (href) => /(^|\/)necesidades\.html#receta-/.test(href);
  const esSesion = (href) => /\/sesiones\//.test(href);

  function plano(t) {
    return String(t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  }

  /** Puntuación de una entrada para una consulta de varias palabras. */
  function puntuar(entrada, palabras) {
    const titulo = plano(entrada.title + " " + (entrada.section || ""));
    const texto = plano(entrada.text);
    let p = 0;
    for (const w of palabras) {
      if (titulo.includes(w)) p += 5;
      else if (texto.includes(w)) p += 1;
      else return 0;          // todas las palabras deben aparecer
    }
    if (esReceta(entrada.href)) p += 6;
    else if (esSesion(entrada.href)) p += 4;
    return p;
  }

  function buscar(indice, consulta, max = 6) {
    const palabras = plano(consulta).split(/\s+/).filter((w) => w.length > 1);
    if (!palabras.length) return [];
    const vistos = new Set();
    return indice
      .map((e) => ({ e, p: puntuar(e, palabras) }))
      .filter((x) => x.p > 0)
      .sort((a, b) => b.p - a.p)
      .filter((x) => { const k = esReceta(x.e.href) ? x.e.href : x.e.href.split("#")[0]; if (vistos.has(k)) return false; vistos.add(k); return true; })
      .slice(0, max)
      .map((x) => x.e);
  }

  function iniciar() {
    const caja = document.querySelector(".necesidad");
    if (!caja) return;
    const form = caja.querySelector("form");
    const entrada = caja.querySelector("input[type=search]");
    const lista = caja.querySelector(".necesidad-resultados");
    let indice = null;
    const raiz = new URL(document.querySelector('meta[name="quarto:offset"]')?.content || "./", location.href);

    async function cargar() {
      if (indice) return indice;
      try { indice = await (await fetch(new URL("search.json", raiz))).json(); } catch (e) { indice = []; }
      return indice;
    }

    async function mostrar(q) {
      const res = buscar(await cargar(), q);
      lista.replaceChildren(...res.map((e) => {
        const li = document.createElement("li");
        const a = document.createElement("a");
        a.href = new URL(e.href, raiz).href;
        const t = document.createElement("strong");
        const tipo = esReceta(e.href) ? "receta" : esSesion(e.href) ? "sesión" : "";
        if (tipo) { const s = document.createElement("span"); s.className = "necesidad-tipo" + (tipo === "receta" ? " necesidad-tipo-receta" : ""); s.textContent = tipo; a.append(s); }
        t.textContent = esReceta(e.href) && e.section ? e.section : e.title;
        a.append(t);
        li.append(a);
        return li;
      }));
      if (!res.length && q.trim()) {
        const li = document.createElement("li");
        li.className = "necesidad-nada";
        li.textContent = "Nada todavía. Prueba con otras palabras o con el buscador de la barra superior.";
        lista.append(li);
      }
    }

    let espera;
    entrada.addEventListener("input", () => { clearTimeout(espera); espera = setTimeout(() => mostrar(entrada.value), 150); });
    form.addEventListener("submit", (ev) => { ev.preventDefault(); mostrar(entrada.value); });
    // Esc o un clic fuera cierran la lista de resultados.
    entrada.addEventListener("keydown", (ev) => { if (ev.key === "Escape") lista.replaceChildren(); });
    document.addEventListener("click", (ev) => { if (!caja.contains(ev.target)) lista.replaceChildren(); });
  }

  if (typeof document !== "undefined") {
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", iniciar);
    else iniciar();
  }
  if (typeof globalThis !== "undefined" && globalThis.__NEC_TEST__) globalThis.__NEC_EXPORTS__ = { plano, puntuar, buscar, esReceta };
})();
