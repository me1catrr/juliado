/* =============================================================================
 * progreso.js: registro mínimo de lo estudiado (sesiones de JuliaDo)
 *
 * Lo inserta scripts/progreso.lua, en línea, solo en las páginas que lo usan:
 *   - pie de sesión     ::: {.sesion-pie data-sesion="J1.5.1"}
 *   - portada «Hoy»     ::: {.hoy-sesiones}  con tarjetas .hoy-tarjeta[data-sesion]
 *   - «Mi progreso»     ::: {.mi-progreso}   con elementos [data-sesion]
 *
 * Una clave por sesión en localStorage: «juliado:v1:sesion:<id>», con el JSON
 * {"estado": "estudiada" | "comprendida", "fecha": "AAAA-MM-DD"}. Sin clave, la
 * sesión está pendiente. Nada sale del navegador y no hay que exportar nada.
 * La lógica pura (siguienteSesion, normalizar…) se prueba con progreso.test.mjs.
 * ========================================================================== */
(function () {
  "use strict";

  const PREFIJO = "juliado:v1:sesion:";
  const ESTADOS = ["pendiente", "estudiada", "comprendida"];
  const ROTULO = { pendiente: "Pendiente", estudiada: "Estudiada", comprendida: "Comprendida" };
  const SIMBOLO = { pendiente: "○", estudiada: "◐", comprendida: "●" };

  /* ---------------------------- lógica pura ---------------------------- */

  /** Valor guardado → {estado, fecha}. Admite el estado como texto suelto. */
  function normalizar(valor) {
    if (valor === null || valor === undefined || valor === "") return { estado: "pendiente", fecha: null };
    let v = valor;
    if (typeof v === "string") {
      try { v = JSON.parse(v); } catch (e) { v = { estado: v }; }
    }
    if (typeof v === "string") v = { estado: v };
    const estado = ESTADOS.includes(v && v.estado) ? v.estado : "pendiente";
    return { estado, fecha: (v && typeof v.fecha === "string") ? v.fecha : null };
  }

  /** Primera sesión de `ids` sin estudiar; si todas lo están, la primera sin comprender;
   *  si todas están comprendidas, null. `estados` es {id: estado}. */
  function siguienteSesion(ids, estados) {
    const de = (id) => (estados && estados[id]) || "pendiente";
    return ids.find((id) => de(id) === "pendiente") ?? ids.find((id) => de(id) !== "comprendida") ?? null;
  }

  /** Fecha local AAAA-MM-DD → «11-12-2026». */
  function fechaCorta(f) {
    const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(f || "");
    return m ? `${m[3]}-${m[2]}-${m[1]}` : "";
  }

  function hoyISO(d = new Date()) {
    const p = (n) => String(n).padStart(2, "0");
    return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
  }

  /* --------------------------- almacenamiento -------------------------- */

  function leer(id) {
    try { return normalizar(localStorage.getItem(PREFIJO + id)); } catch (e) { return normalizar(null); }
  }
  function fijar(id, estado) {
    try {
      if (estado === "pendiente") localStorage.removeItem(PREFIJO + id);
      else localStorage.setItem(PREFIJO + id, JSON.stringify({ estado, fecha: hoyISO() }));
    } catch (e) { /* sin almacenamiento: no se guarda */ }
  }

  /* ------------------------------- DOM --------------------------------- */

  function el(tag, props, ...hijos) {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(props || {})) {
      if (k === "class") e.className = v;
      else if (k === "text") e.textContent = v;
      else if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
      else e.setAttribute(k, v);
    }
    hijos.flat().forEach((h) => h && e.append(h));
    return e;
  }

  function chip(estado, fecha) {
    return el("span", { class: `prog-chip prog-${estado}`, text: `${SIMBOLO[estado]} ${ROTULO[estado]}${fecha ? " · " + fechaCorta(fecha) : ""}` });
  }

  /** Pie de sesión: dos botones de estado y una línea con lo guardado. */
  function pieSesion(pie) {
    const id = pie.dataset.sesion;
    if (!id) return;
    const caja = el("div", { class: "prog-botones", role: "group", "aria-label": "Registro de la sesión" });
    const linea = el("p", { class: "prog-linea", "aria-live": "polite" });
    const b1 = el("button", { type: "button", class: "prog-btn" });
    const b2 = el("button", { type: "button", class: "prog-btn prog-btn-sec" });
    function pintar() {
      const { estado, fecha } = leer(id);
      b1.textContent = estado === "pendiente" ? "Marcar como estudiada" : "✓ Estudiada";
      b1.setAttribute("aria-pressed", String(estado !== "pendiente"));
      b2.textContent = estado === "comprendida" ? "● La he comprendido" : "La he comprendido";
      b2.setAttribute("aria-pressed", String(estado === "comprendida"));
      linea.textContent = estado === "pendiente"
        ? "Marca de este navegador. El registro común a tus equipos, en el REPL: hecho() al estudiarla, comprendida() al superar su Verificar."
        : `${ROTULO[estado]} el ${fechaCorta(fecha)} en este navegador. En el REPL, hecho() o comprendida() lo dejan en iCloud.`;
    }
    b1.addEventListener("click", () => { fijar(id, leer(id).estado === "pendiente" ? "estudiada" : "pendiente"); pintar(); });
    b2.addEventListener("click", () => { fijar(id, leer(id).estado === "comprendida" ? "estudiada" : "comprendida"); pintar(); });
    caja.append(b1, b2);
    pie.prepend(caja, linea);
    pintar();
  }

  /** Portada: muestra la tarjeta de la sesión por la que seguir. */
  function portada(bloque) {
    const tarjetas = Array.from(bloque.querySelectorAll(".hoy-tarjeta[data-sesion]"));
    if (!tarjetas.length) return;
    const ids = tarjetas.map((t) => t.dataset.sesion);
    const estados = Object.fromEntries(ids.map((id) => [id, leer(id).estado]));
    const elegida = siguienteSesion(ids, estados) ?? ids[0];
    bloque.classList.add("prog-listo");
    for (const t of tarjetas) {
      const es = t.dataset.sesion === elegida;
      t.hidden = !es;
      t.classList.toggle("hoy-activa", es);
    }
    for (const a of document.querySelectorAll(".hoy-lista [data-sesion]")) a.classList.toggle("hoy-actual", a.dataset.sesion === elegida);
    const aviso = tarjetas.find((t) => t.dataset.sesion === elegida)?.querySelector(".hoy-estado");
    if (aviso) {
      const hechas = ids.filter((id) => estados[id] !== "pendiente").length;
      aviso.textContent = hechas === 0 ? "Empieza por aquí."
        : siguienteSesion(ids, estados) === null ? "Has comprendido todas las sesiones disponibles: repasa la que quieras o mira el mapa."
        : `Sigue por aquí · ${hechas} de ${ids.length} sesiones estudiadas.`;
    }
  }

  /** «Mi progreso»: estado y fecha de cada sesión de la lista. */
  function miProgreso(bloque) {
    for (const item of bloque.querySelectorAll("[data-sesion]")) {
      const { estado, fecha } = leer(item.dataset.sesion);
      item.querySelector(".prog-chip")?.remove();
      item.dataset.estado = estado;
      item.append(chip(estado, fecha));
    }
  }

  function iniciar() {
    document.querySelectorAll(".sesion-pie[data-sesion]").forEach(pieSesion);
    document.querySelectorAll(".hoy-sesiones").forEach(portada);
    document.querySelectorAll(".mi-progreso").forEach(miProgreso);
  }

  if (typeof document !== "undefined") {
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", iniciar);
    else iniciar();
  }

  if (typeof globalThis !== "undefined" && globalThis.__PROG_TEST__) {
    globalThis.__PROG_EXPORTS__ = { normalizar, siguienteSesion, fechaCorta, hoyISO, PREFIJO };
  }
})();
