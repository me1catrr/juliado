/* =============================================================================
 * necesidad.js: buscador «Resolver una necesidad» de la portada.
 *
 * Busca en el índice que Quarto genera para su propio buscador (search.json), así
 * que encuentra sesiones, píldoras y secciones de todas las unidades sin mantener
 * otra lista. Prioriza las recetas («¿Cómo hago…?», necesidades.html), luego las
 * sesiones, y dentro de cada una los títulos. Sin JavaScript, el formulario abre la
 * página de recetas filtrada. Admite sinónimos y raíces («filtrar» encuentra «filtro»,
 * «más rápido» encuentra «rendimiento»).
 * ========================================================================== */
(function () {
  "use strict";

  /** Texto sin tildes y en minúsculas, para comparar. */
  const esReceta = (href) => /(^|\/)necesidades\.html#receta-/.test(href);
  const esSesion = (href) => /\/sesiones\//.test(href);

  function plano(t) {
    return String(t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  }

  /** Sinónimos y formas habituales: una palabra de la consulta vale si aparece ella o
   *  cualquiera de su grupo. Se amplía cuando una búsqueda real no encuentra lo que debía. */
  const GRUPOS = [
    ["red", "50", "notch", "linea", "interferencia"],
    ["espectro", "espectral", "welch", "psd", "frecuencia", "frecuencias", "potencia"],
    ["filtrar", "filtro", "filtros", "filtrado", "filtfilt"],
    ["fecha", "fechas", "hora", "horas", "utc", "zona", "datetime", "timestamp"],
    ["rapido", "rapida", "lento", "lenta", "rendimiento", "velocidad", "tarda", "benchmark", "memoria"],
    ["test", "tests", "prueba", "pruebas", "verificar", "comprobar", "contrato"],
    ["leer", "cargar", "abrir", "importar", "lectura"],
    ["actigrafia", "acelerometro", "enmo", "epoch", "epochs", "actividad"],
    ["eeg", "brainvision", "vhdr", "electroencefalograma", "canal", "canales"],
    ["agrupar", "groupby", "combine", "resumir", "dia", "dias", "diario", "media"],
    ["trasponer", "traspuesta", "permutedims", "orientacion", "dimensiones", "size"],
  ].map((g) => g.map(plano));

  /** Formas aceptables de una palabra: ella, su raíz (las 5 primeras letras si es larga)
   *  y su grupo de sinónimos. */
  function formas(w) {
    const f = new Set([w]);
    if (w.length > 5) f.add(w.slice(0, 5));
    for (const g of GRUPOS) if (g.includes(w)) g.forEach((x) => f.add(x));
    return [...f];
  }
  const palabraEntera = (texto, w) => new RegExp(`(^|[^a-z0-9])${w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}([^a-z0-9]|$)`).test(texto);

  /** Puntuación de un título y un texto para una lista de palabras ya normalizadas.
   *  Todas las palabras (o un sinónimo) deben aparecer; pesan más en el título, y más
   *  si la coincidencia es exacta y como palabra entera. */
  function puntuarTexto(titulo, texto, palabras) {
    titulo = plano(titulo); texto = plano(texto);
    let p = 0;
    for (const w of palabras) {
      const fs = formas(w);
      if (palabraEntera(titulo, w)) p += 8;
      else if (fs.some((x) => titulo.includes(x))) p += 5;
      else if (palabraEntera(texto, w)) p += 2;
      else if (fs.some((x) => texto.includes(x))) p += 1;
      else return 0;          // todas las palabras deben aparecer
    }
    return p;
  }

  /** Puntuación de una entrada del índice de Quarto. */
  function puntuar(entrada, palabras) {
    let p = puntuarTexto(entrada.title + " " + (entrada.section || ""), entrada.text, palabras);
    if (!p) return 0;
    if (esReceta(entrada.href)) p += 6;
    else if (esSesion(entrada.href)) p += 4;
    else if (/(^|\/)laboratorio\//.test(entrada.href)) p += 3;
    return p;
  }

  /** Palabras vacías: no ayudan a distinguir una receta de otra. */
  const VACIAS = new Set(["como", "hago", "hacer", "quiero", "puedo", "mas", "muy", "una", "uno", "unos", "unas", "los", "las", "del", "con", "sin", "por", "para", "que", "mis", "mi", "de", "la", "el", "en", "un", "y", "o", "a", "al", "se", "lo", "su", "sus"]);
  const palabrasDe = (consulta) => plano(consulta).split(/[^a-z0-9]+/).filter((w) => (w.length > 1 || /\d/.test(w)) && !VACIAS.has(w));

  function buscar(indice, consulta, max = 6) {
    const palabras = palabrasDe(consulta);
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
    if (!caja || !caja.querySelector(".necesidad-resultados")) return;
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
  // La página de recetas usa la misma puntuación para ordenar y filtrar (necesidades.qmd).
  if (typeof window !== "undefined") window.JuliaDoBuscador = { plano, puntuarTexto, palabrasDe };
  if (typeof globalThis !== "undefined" && globalThis.__NEC_TEST__) globalThis.__NEC_EXPORTS__ = { plano, puntuar, puntuarTexto, palabrasDe, buscar, esReceta };
})();
