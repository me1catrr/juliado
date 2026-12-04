// Guardia de privacidad del nivel J4: lo público solo lleva datos sintéticos.
// Quarto la ejecuta tras cada render (post-render); también se lanza a mano y en el CI:
//   quarto run scripts/guardia_j4.ts
// Recorre las fuentes de J4, sus resultados congelados (_freeze), la salida web (_site) y
// el registro sintético, y falla si aparece algo que solo existe en el entorno privado.
import { join, relative, resolve } from "node:path";

export const PATRONES: { nombre: string; re: RegExp }[] = [
  { nombre: "código de sujeto real", re: /\bsub-MC?\d+\b/ },
  { nombre: "ruta absoluta de un usuario", re: /\/Users\/[A-Za-z0-9._-]+/ },
  { nombre: "ruta del proyecto privado", re: /Proyectos\/NeuroMIND/ },
  { nombre: "marca de tiempo de BrainVision (fecha del registro)", re: /\b(19|20)\d{18}\b/ },
];

// Carpetas que se examinan, relativas a la raíz del proyecto.
export const CARPETAS = ["j4-neuromind", "_freeze/j4-neuromind", "datos/sinteticos/mindem-mini"];

const TEXTO = /\.(qmd|md|jl|toml|json|csv|tsv|yml|yaml|tex|svg|html|js|css|txt|vhdr|vmrk|lean|py)$/i;
const MAX_BYTES = 20 * 1024 * 1024;

export interface Hallazgo {
  fichero: string;
  linea: number;
  patron: string;
  texto: string;
}

function* ficheros(dir: string): Generator<string> {
  let entradas: Deno.DirEntry[];
  try {
    entradas = [...Deno.readDirSync(dir)];
  } catch (error) {
    if (error instanceof Deno.errors.NotFound) return;
    throw error;
  }
  for (const e of entradas) {
    const ruta = join(dir, e.name);
    if (e.isDirectory) yield* ficheros(ruta);
    else if (e.isFile && TEXTO.test(e.name)) yield ruta;
  }
}

export function examinarTexto(texto: string): { linea: number; patron: string; texto: string }[] {
  const hallazgos = [];
  const lineas = texto.split("\n");
  for (let i = 0; i < lineas.length; i++) {
    for (const p of PATRONES) {
      const m = lineas[i].match(p.re);
      if (m) hallazgos.push({ linea: i + 1, patron: p.nombre, texto: m[0] });
    }
  }
  return hallazgos;
}

/** Examina las carpetas de J4 bajo `raiz` y, si se indica, la salida web `salida`. */
export function examinar(raiz: string, salida = ""): Hallazgo[] {
  const base = resolve(raiz);
  const dirs = CARPETAS.map((c) => join(base, c));
  if (salida.trim()) dirs.push(join(resolve(salida), "j4-neuromind"));
  const hallazgos: Hallazgo[] = [];
  for (const dir of dirs) {
    for (const f of ficheros(dir)) {
      if (Deno.statSync(f).size > MAX_BYTES) continue;
      for (const h of examinarTexto(Deno.readTextFileSync(f))) {
        hallazgos.push({ fichero: relative(base, f), ...h });
      }
    }
  }
  return hallazgos;
}

export function comprobar(raiz: string, salida = ""): void {
  const hallazgos = examinar(raiz, salida);
  if (hallazgos.length === 0) return;
  const lista = hallazgos.slice(0, 20)
    .map((h) => `  ${h.fichero}:${h.linea}  ${h.patron}: ${h.texto}`).join("\n");
  throw new Error(
    `Publicación bloqueada: J4 solo publica datos sintéticos y hay ${hallazgos.length} ` +
      `coincidencia(s) con contenido del entorno privado.\n${lista}\n` +
      "Corrige la página o su salida y vuelve a compilar. No se ha borrado nada.",
  );
}

if (import.meta.main) {
  const raiz = Deno.env.get("QUARTO_PROJECT_DIR") ?? Deno.cwd();
  comprobar(raiz, Deno.env.get("QUARTO_PROJECT_OUTPUT_DIR") ?? join(raiz, "_site"));
}
