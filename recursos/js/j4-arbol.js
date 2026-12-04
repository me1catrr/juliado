// Nivel J4: mapa del itinerario y árbol de llamadas del motor, en el navegador.
// Sin dependencias: lee j4-neuromind/arbol.json (lo genera scripts/arbol_j4.jl) y
// j4-neuromind/progreso.csv (lo edita solo el autor) y dibuja con el DOM.
//   <div id="j4-mapa"  data-arbol="arbol.json" data-progreso="progreso.csv"></div>
//   <div id="j4-arbol" data-arbol="arbol.json" data-progreso="progreso.csv"></div>
// La lógica pura se prueba con: deno test --no-check --allow-read recursos/js/
(() => {
  "use strict";

  // ───────────────────────── Lógica pura ─────────────────────────

  /** CSV sencillo: primera fila de cabeceras, comillas dobles opcionales, `#` comenta. */
  function parseCSV(texto) {
    const filas = [];
    for (const linea of String(texto).split(/\r?\n/)) {
      if (!linea.trim() || linea.trimStart().startsWith("#")) continue;
      const celdas = [];
      let actual = "", dentro = false;
      for (let i = 0; i < linea.length; i++) {
        const c = linea[i];
        if (dentro) {
          if (c === '"' && linea[i + 1] === '"') { actual += '"'; i++; }
          else if (c === '"') dentro = false;
          else actual += c;
        } else if (c === '"') dentro = true;
        else if (c === ",") { celdas.push(actual.trim()); actual = ""; }
        else actual += c;
      }
      celdas.push(actual.trim());
      filas.push(celdas);
    }
    if (filas.length === 0) return [];
    const cab = filas[0];
    return filas.slice(1).map((f) => Object.fromEntries(cab.map((k, i) => [k, f[i] ?? ""])));
  }

  /** Estado normalizado de una fila de progreso: "estudiada", "en curso" o "". */
  function normalizaEstado(texto) {
    const t = String(texto ?? "").trim().toLowerCase();
    if (t === "estudiada" || t === "estudiado") return "estudiada";
    if (t === "en curso" || t === "en-curso") return "en curso";
    return "";
  }

  /** Mapa id → estado. El id es el de una unidad (J4.5) o el nombre de una rutina. */
  function leerProgreso(filas) {
    const m = new Map();
    for (const f of filas) {
      const e = normalizaEstado(f.estado);
      if (f.id && e) m.set(f.id, e);
    }
    return m;
  }

  /** Índices del árbol: nodo por id, nodos por nombre y quién llama a cada uno. */
  function indexar(arbol) {
    const porId = new Map(), porNombre = new Map(), llamadores = new Map();
    for (const n of arbol.nodos) {
      porId.set(n.id, n);
      if (!porNombre.has(n.nombre)) porNombre.set(n.nombre, []);
      porNombre.get(n.nombre).push(n);
    }
    for (const n of arbol.nodos) {
      for (const d of n.llama) {
        if (!llamadores.has(d)) llamadores.set(d, []);
        llamadores.get(d).push(n.id);
      }
    }
    const desdeScript = new Map();
    for (const e of arbol.entradas) {
      for (const d of e.llama) {
        if (!desdeScript.has(d)) desdeScript.set(d, []);
        desdeScript.get(d).push(e.script);
      }
    }
    return { porId, porNombre, llamadores, desdeScript };
  }

  /** Ids alcanzables desde los scripts de entrada siguiendo las llamadas estáticas. */
  function alcanzables(arbol, idx) {
    const vistos = new Set();
    const pila = arbol.entradas.flatMap((e) => e.llama);
    while (pila.length) {
      const id = pila.pop();
      if (vistos.has(id) || !idx.porId.has(id)) continue;
      vistos.add(id);
      for (const d of idx.porId.get(id).llama) pila.push(d);
    }
    return vistos;
  }

  /** Una rutina cuenta como estudiada si lo está ella o lo está su unidad. */
  function rutinaEstudiada(n, progreso) {
    return progreso.get(n.nombre) === "estudiada" || progreso.get(n.unidad) === "estudiada";
  }

  /** Resumen del itinerario: por unidad y en total, y cuál es el siguiente paso. */
  function resumir(arbol, progreso) {
    const unidades = arbol.unidades.map((u) => {
      const rutinas = arbol.nodos.filter((n) => n.unidad === u.id);
      return {
        ...u,
        estado: progreso.get(u.id) ?? "",
        rutinas: rutinas.length,
        cientificas: rutinas.filter((n) => n.relevancia === "científica").length,
        estudiadas: rutinas.filter((n) => rutinaEstudiada(n, progreso)).length,
      };
    });
    const siguiente = unidades.find((u) => u.estado !== "estudiada") ?? null;
    return {
      unidades,
      siguiente,
      totalUnidades: unidades.length,
      unidadesEstudiadas: unidades.filter((u) => u.estado === "estudiada").length,
      unidadesPreparadas: unidades.filter((u) => u.preparada).length,
      totalRutinas: arbol.nodos.length,
      rutinasEstudiadas: arbol.nodos.filter((n) => rutinaEstudiada(n, progreso)).length,
    };
  }

  /** Nodos cuyo nombre contiene el texto (sin distinguir mayúsculas), los exactos primero. */
  function buscar(arbol, texto, max = 30) {
    const t = String(texto).trim().toLowerCase();
    if (!t) return [];
    const r = arbol.nodos.filter((n) => n.nombre.toLowerCase().includes(t));
    r.sort((a, b) =>
      (a.nombre.toLowerCase() === t ? 0 : 1) - (b.nombre.toLowerCase() === t ? 0 : 1) ||
      a.nombre.length - b.nombre.length || a.nombre.localeCompare(b.nombre));
    return r.slice(0, max);
  }

  if (typeof globalThis !== "undefined" && globalThis.__J4_TEST__) {
    globalThis.__J4_EXPORTS__ = {
      parseCSV, normalizaEstado, leerProgreso, indexar, alcanzables, rutinaEstudiada, resumir, buscar,
    };
    return;
  }

  // ───────────────────────── DOM ─────────────────────────

  function h(etiqueta, attrs = {}, ...hijos) {
    const el = document.createElement(etiqueta);
    for (const [k, v] of Object.entries(attrs)) {
      if (v === false || v === null || v === undefined) continue;
      if (k === "class") el.className = v;
      else if (k.startsWith("on")) el.addEventListener(k.slice(2), v);
      else el.setAttribute(k, v === true ? "" : v);
    }
    for (const hijo of hijos.flat()) {
      if (hijo === null || hijo === undefined || hijo === false) continue;
      el.append(hijo.nodeType ? hijo : document.createTextNode(String(hijo)));
    }
    return el;
  }

  /** `append` que ignora los huecos (null, undefined, false). */
  const poner = (el, ...hijos) => el.append(...hijos.flat().filter((x) => x !== null && x !== undefined && x !== false));

  const SIMBOLO = { "científica": "●", "computacional": "◆", "auxiliar": "·" };
  const num = (n) => n.toLocaleString("es-ES");

  async function cargar(el) {
    const [ra, rp] = await Promise.all([
      fetch(el.dataset.arbol),
      fetch(el.dataset.progreso).catch(() => null),
    ]);
    if (!ra.ok) throw new Error("No se ha podido leer " + el.dataset.arbol);
    const arbol = await ra.json();
    const progreso = leerProgreso(rp && rp.ok ? parseCSV(await rp.text()) : []);
    return { arbol, progreso };
  }

  function chipEstado(estado) {
    if (estado === "estudiada") return h("span", { class: "j4-chip j4-estudiada" }, "✓ Estudiada");
    if (estado === "en curso") return h("span", { class: "j4-chip j4-encurso" }, "◐ En curso");
    return h("span", { class: "j4-chip j4-sinestudiar" }, "○ Sin estudiar");
  }

  // ─────────── Portada del nivel: posición, mapa y competencias ───────────

  function montarMapa(el, { arbol, progreso }) {
    const r = resumir(arbol, progreso);
    const base = el.dataset.base ?? "";
    el.textContent = "";

    // Tu posición
    const s = r.siguiente;
    const posicion = h("div", { class: "j4-posicion" },
      h("div", { class: "j4-cifra" }, h("strong", {}, `${r.unidadesEstudiadas} de ${r.totalUnidades}`), h("span", {}, "unidades estudiadas")),
      h("div", { class: "j4-cifra" }, h("strong", {}, `${num(r.rutinasEstudiadas)} de ${num(r.totalRutinas)}`), h("span", {}, "rutinas del motor estudiadas")),
      h("div", { class: "j4-cifra" }, h("strong", {}, `${r.unidadesPreparadas} de ${r.totalUnidades}`), h("span", {}, "unidades preparadas")),
      h("div", { class: "j4-siguiente" },
        h("span", {}, "Siguiente paso"),
        s === null ? h("strong", {}, "Itinerario completo")
          : s.preparada ? h("a", { href: base + s.ruta }, `${s.id} · ${s.titulo}`)
          : h("strong", {}, `${s.id} · ${s.titulo} (aún sin preparar)`)),
    );
    el.append(posicion);

    // Mapa por grupos, en el orden real de los datos
    const detalle = h("div", { class: "j4-detalle", "aria-live": "polite" });
    const grupos = [];
    for (const u of r.unidades) {
      let g = grupos.find((x) => x.nombre === u.grupo);
      if (!g) grupos.push(g = { nombre: u.grupo, unidades: [] });
      g.unidades.push(u);
    }
    const mapa = h("div", { class: "j4-mapa" });
    let elegida = null;
    const mostrar = (u, boton, mover = true) => {
      if (elegida) elegida.setAttribute("aria-pressed", "false");
      elegida = boton;
      boton.setAttribute("aria-pressed", "true");
      const rutinas = arbol.nodos.filter((n) => n.unidad === u.id);
      const orden = { "científica": 0, "computacional": 1, "auxiliar": 2 };
      rutinas.sort((a, b) => orden[a.relevancia] - orden[b.relevancia] || a.nombre.localeCompare(b.nombre));
      const lista = (titulo, items) => h("div", {}, h("h4", {}, titulo), h("ul", {}, items.map((t) => h("li", {}, t))));
      detalle.textContent = "";
      poner(detalle,
        h("h3", {}, `${u.id} · ${u.titulo}`),
        h("p", { class: "j4-tramo" }, u.rama),
        h("p", {}, u.preparada ? h("span", { class: "j4-chip j4-preparada" }, "▣ Preparada") : h("span", { class: "j4-chip j4-sinpreparar" }, "□ Sin preparar"), " ", chipEstado(u.estado),
          u.requiere.length ? ` Requiere ${u.requiere.join(", ")}.` : ""),
        h("div", { class: "j4-columnas" }, lista("Julia profesional", u.julia), lista("EEG y señal", u.eeg)),
        h("h4", {}, `Rutinas del motor (${u.rutinas}; ${u.cientificas} científicas)`),
        h("p", { class: "j4-rutinas" }, rutinas.slice(0, 40).map((n) =>
          h("a", { href: `${base}arbol.html#${encodeURIComponent(n.id)}`, title: `${n.relevancia} · ${n.fichero}:${n.linea}` },
            `${SIMBOLO[n.relevancia]} ${n.nombre}`)),
          rutinas.length > 40 ? h("span", {}, ` … y ${rutinas.length - 40} más en el árbol`) : null),
        u.preparada ? h("p", {}, h("a", { class: "btn btn-primary btn-sm", href: base + u.ruta }, `Abrir ${u.id}`)) : null,
      );
      if (mover) detalle.scrollIntoView({ behavior: "smooth", block: "nearest" });
    };
    for (const g of grupos) {
      const fila = h("div", { class: "j4-grupo" }, h("h3", {}, g.nombre));
      const tarjetas = h("div", { class: "j4-unidades" });
      for (const u of g.unidades) {
        const clase = "j4-unidad" + (u.preparada ? "" : " j4-pendiente") + (u.estado === "estudiada" ? " j4-hecha" : "") + (s && s.id === u.id ? " j4-actual" : "");
        const boton = h("button", { type: "button", class: clase, "aria-pressed": "false", onclick: () => mostrar(u, boton) },
          h("span", { class: "j4-id" }, u.id),
          h("span", { class: "j4-titulo" }, u.titulo),
          h("span", { class: "j4-meta" }, `${u.rutinas} rutinas · `,
            !u.preparada ? "□ sin preparar" : u.estado === "estudiada" ? "✓ estudiada" : u.estado === "en curso" ? "◐ en curso" : "▣ preparada, ○ sin estudiar"),
          s && s.id === u.id ? h("span", { class: "j4-aqui" }, "Estás aquí") : null,
        );
        tarjetas.append(boton);
        if (s && s.id === u.id) queueMicrotask(() => mostrar(u, boton, false));
      }
      fila.append(tarjetas);
      mapa.append(fila);
    }
    el.append(mapa, detalle);

    // Competencias y conceptos
    const comp = document.getElementById("j4-competencias");
    if (comp) {
      const columna = (titulo, campo) => {
        const total = r.unidades.reduce((a, u) => a + u[campo].length, 0);
        const hechas = r.unidades.filter((u) => u.estado === "estudiada").reduce((a, u) => a + u[campo].length, 0);
        return h("div", {},
          h("h3", {}, `${titulo}: ${hechas} de ${total}`),
          h("ul", { class: "j4-competencias" }, r.unidades.flatMap((u) => u[campo].map((t) =>
            h("li", { class: u.estado === "estudiada" ? "j4-hecha" : "" },
              h("span", { "aria-hidden": "true" }, u.estado === "estudiada" ? "✓ " : "○ "), t, " ", h("small", {}, u.id))))));
      };
      comp.textContent = "";
      comp.append(h("div", { class: "j4-columnas" }, columna("Julia profesional", "julia"), columna("EEG y señal", "eeg")));
    }
  }

  // ─────────── Página del árbol ───────────

  function montarArbol(el, { arbol, progreso }) {
    const idx = indexar(arbol);
    const dentro = alcanzables(arbol, idx);
    const unidad = new Map(arbol.unidades.map((u) => [u.id, u]));
    el.textContent = "";

    const ficha = h("div", { class: "j4-ficha", role: "region", "aria-label": "Ficha de la rutina", "aria-live": "polite" },
      h("p", { class: "j4-vacio" }, "Elige una rutina del árbol o búscala por su nombre para ver su ficha."));
    const visibles = new Set(["científica", "computacional", "auxiliar"]);

    const enlaceNodo = (id) => {
      const n = idx.porId.get(id);
      return h("button", { type: "button", class: "j4-enlace", onclick: () => elegir(id) },
        `${SIMBOLO[n.relevancia]} ${n.nombre}`, n.ambito === "nucleo" ? null : h("small", {}, ` ${n.ambito}`));
    };

    function elegir(id, mover = true) {
      const n = idx.porId.get(id);
      if (!n) return;
      const u = unidad.get(n.unidad);
      const quien = idx.llamadores.get(id) ?? [];
      const scripts = idx.desdeScript.get(id) ?? [];
      const fila = (k, v) => h("tr", {}, h("th", { scope: "row" }, k), h("td", {}, v));
      ficha.textContent = "";
      poner(ficha,
        h("h3", {}, n.nombre),
        h("pre", { class: "j4-firma" }, n.firma),
        h("table", { class: "j4-datos" }, h("tbody", {},
          fila("Fichero", `motor/${n.fichero}, líneas ${n.linea}–${n.fin}`),
          fila("Ámbito", n.ambito),
          fila("Unidad", u ? (u.preparada ? h("a", { href: u.ruta }, `${u.id} · ${u.titulo}`) : `${u.id} · ${u.titulo} (sin preparar)`) : "—"),
          fila("Relevancia", `${SIMBOLO[n.relevancia]} ${n.relevancia}`),
          fila("Estudio", rutinaEstudiada(n, progreso) ? "✓ estudiada" : "○ sin estudiar"),
          fila("Interfaz", [n.exportada ? "exportada" : "interna", n.doc ? "con docstring" : "sin docstring", n.atlas ? "con ficha en el Atlas" : null].filter(Boolean).join(" · ")),
          fila("Alcance", dentro.has(id) ? "alcanzable desde un script de entrada" : "no alcanzada desde ningún script de entrada"),
        )),
        h("h4", {}, "Evidencias"),
        h("ul", { class: "j4-evidencias" },
          h("li", {}, h("strong", {}, "Estática: "), `llama a ${n.llama.length} rutina(s) y la llaman ${quien.length + scripts.length}, según el árbol sintáctico.`),
          h("li", {}, h("strong", {}, "Despacho: "), n.metodos.length > 1 ? `${n.metodos.length} métodos definidos; cuál se elige depende de los tipos de los argumentos.` : "un solo método definido."),
          h("li", { class: "j4-pendiente" }, h("strong", {}, "Cobertura de líneas: "), "sin medir todavía."),
          h("li", { class: "j4-pendiente" }, h("strong", {}, "Traza de ejecución: "), "sin registrar todavía."),
        ),
        n.metodos.length > 1 ? h("div", {}, h("h4", {}, "Métodos"), h("ol", { class: "j4-metodos" }, n.metodos.map((m) => h("li", {}, h("code", {}, m.firma), h("small", {}, ` motor/${m.fichero}:${m.linea}`))))) : null,
        h("h4", {}, `Llama a (${n.llama.length})`),
        n.llama.length ? h("p", { class: "j4-rutinas" }, n.llama.map(enlaceNodo)) : h("p", { class: "j4-vacio" }, "A ninguna otra rutina del motor."),
        h("h4", {}, `La llaman (${quien.length + scripts.length})`),
        quien.length + scripts.length
          ? h("p", { class: "j4-rutinas" }, scripts.map((sc) => h("span", { class: "j4-script" }, `▶ ${sc}`)), quien.map(enlaceNodo))
          : h("p", { class: "j4-vacio" }, "Ninguna rutina del motor la llama por su nombre."),
      );
      if (mover) {
        history.replaceState(null, "", "#" + encodeURIComponent(id));
        if (ficha.getBoundingClientRect().top < 0 || ficha.getBoundingClientRect().top > innerHeight * 0.8) ficha.scrollIntoView({ behavior: "smooth", block: "nearest" });
      }
    }

    // Una rama: <details> que crea a sus hijos al abrirse. `camino` evita los ciclos.
    function rama(id, camino) {
      const n = idx.porId.get(id);
      const rotulo = [
        h("span", { class: "j4-rel", title: n.relevancia, "aria-label": n.relevancia }, SIMBOLO[n.relevancia]),
        h("code", {}, n.nombre),
        h("span", { class: "j4-u" }, n.unidad),
        n.metodos.length > 1 ? h("span", { class: "j4-m", title: "despacho múltiple" }, `${n.metodos.length} métodos`) : null,
        rutinaEstudiada(n, progreso) ? h("span", { class: "j4-ok", title: "estudiada" }, "✓") : null,
      ];
      const ciclo = camino.includes(id);
      if (n.llama.length === 0 || ciclo) {
        return h("div", { class: "j4-hoja", "data-rel": n.relevancia },
          h("button", { type: "button", class: "j4-nodo", onclick: () => elegir(id) }, rotulo, ciclo ? h("span", { class: "j4-ciclo" }, "↻ ya abierta más arriba") : null));
      }
      const d = h("details", { class: "j4-rama", "data-rel": n.relevancia }, h("summary", {}, rotulo));
      d.addEventListener("toggle", () => {
        if (d.open && d.children.length === 1) {
          d.append(h("div", { class: "j4-hijos" }, n.llama.filter((x) => idx.porId.has(x)).map((x) => rama(x, [...camino, id]))));
        }
        if (d.open) elegir(id, false);
      });
      d.querySelector("summary").addEventListener("click", () => elegir(id, false));
      return d;
    }

    // Barra: búsqueda y filtro por relevancia
    const resultados = h("div", { class: "j4-resultados" });
    const entrada = h("input", { type: "search", id: "j4-buscar", placeholder: "p. ej. stage_load, wpli, _filt", autocomplete: "off", spellcheck: "false",
      oninput: () => {
        resultados.textContent = "";
        for (const n of buscar(arbol, entrada.value)) resultados.append(enlaceNodo(n.id));
        if (entrada.value.trim() && !resultados.children.length) resultados.append(h("span", { class: "j4-vacio" }, "Ninguna rutina con ese nombre."));
      } });
    const filtros = h("fieldset", { class: "j4-filtros" }, h("legend", {}, "Mostrar"),
      ["científica", "computacional", "auxiliar"].map((rel) => h("label", {},
        h("input", { type: "checkbox", checked: true, onchange: (e) => {
          e.target.checked ? visibles.add(rel) : visibles.delete(rel);
          el.dataset.ocultas = ["científica", "computacional", "auxiliar"].filter((x) => !visibles.has(x)).join(" ");
        } }),
        ` ${SIMBOLO[rel]} ${rel} (${arbol.nodos.filter((n) => n.relevancia === rel).length})`)));
    const barra = h("div", { class: "j4-barra" },
      h("label", { for: "j4-buscar" }, "Buscar una rutina"), entrada, filtros, resultados);

    // Tronco: un bloque por script de entrada
    const tronco = h("div", { class: "j4-tronco" });
    // En el orden en que viajan los datos, no en el alfabético
    const ORDEN = ["audit_full_dataset", "build_bids_full", "comparar_bids", "run_single_subject", "exportar_carga",
      "run_batch_pipeline", "run_transversal_analysis", "run_longitudinal_analysis", "launch_dashboard"];
    const puesto = (e) => { const i = ORDEN.findIndex((x) => e.script.endsWith(`/${x}.jl`)); return i < 0 ? ORDEN.length : i; };
    for (const e of [...arbol.entradas].sort((a, b) => puesto(a) - puesto(b) || a.script.localeCompare(b.script))) {
      const bloque = h("details", { class: "j4-entrada", open: e.script.endsWith("run_single_subject.jl") },
        h("summary", {}, h("span", { class: "j4-script" }, `▶ ${e.script}`), h("small", {}, ` ${num(e.lineas)} líneas`)),
        h("div", { class: "j4-hijos" }, e.llama.filter((x) => idx.porId.has(x)).map((x) => rama(x, []))));
      tronco.append(bloque);
    }

    // Lo que ningún script alcanza, por ámbito
    const fuera = arbol.nodos.filter((n) => !dentro.has(n.id));
    const porAmbito = new Map();
    for (const n of fuera) {
      if (!porAmbito.has(n.ambito)) porAmbito.set(n.ambito, []);
      porAmbito.get(n.ambito).push(n);
    }
    const noAlcanzadas = h("details", { class: "j4-entrada j4-fuera" },
      h("summary", {}, h("span", { class: "j4-script" }, "Rutinas que ningún script de entrada alcanza"), h("small", {}, ` ${num(fuera.length)} de ${num(arbol.nodos.length)}`)),
      h("p", { class: "j4-nota" }, "Según el análisis estático. Incluye los visores (cada uno es un programa aparte), las rutinas que solo usan los tests y las que se invocan de forma dinámica, que este análisis no ve."),
      [...porAmbito.entries()].sort((a, b) => a[0].localeCompare(b[0])).map(([amb, ns]) =>
        h("details", { class: "j4-rama" }, h("summary", {}, h("code", {}, amb), h("span", { class: "j4-u" }, `${ns.length} rutinas`)),
          h("p", { class: "j4-rutinas" }, ns.sort((a, b) => a.nombre.localeCompare(b.nombre)).map((n) => enlaceNodo(n.id))))));

    el.append(barra, h("div", { class: "j4-dos" }, h("div", { class: "j4-izq" }, tronco, noAlcanzadas), ficha));

    // Abre el tronco del pipeline y atiende al ancla (#id o #nombre)
    const primera = tronco.querySelector("details[open] details.j4-rama");
    if (primera) primera.open = true;
    const ancla = decodeURIComponent(location.hash.slice(1));
    if (ancla) {
      const id = idx.porId.has(ancla) ? ancla : (idx.porNombre.get(ancla) ?? [])[0]?.id;
      if (id) elegir(id, false);
    }
    addEventListener("hashchange", () => {
      const a = decodeURIComponent(location.hash.slice(1));
      if (idx.porId.has(a)) elegir(a, false);
    });
  }

  function arrancar() {
    for (const [id, montar] of [["j4-mapa", montarMapa], ["j4-arbol", montarArbol]]) {
      const el = document.getElementById(id);
      if (!el) continue;
      cargar(el).then((datos) => montar(el, datos)).catch((error) => {
        el.textContent = "";
        el.append(h("p", { class: "j4-error" }, `No se ha podido dibujar: ${error.message}. Debajo tienes la versión estática.`));
      });
    }
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", arrancar);
  else arrancar();
})();
