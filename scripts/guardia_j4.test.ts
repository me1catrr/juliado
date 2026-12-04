// deno test --no-check --allow-read --allow-write scripts/guardia_j4.test.ts
import { strict as assert } from "node:assert";
import { join } from "node:path";
import { comprobar, examinar, examinarTexto } from "./guardia_j4.ts";

// Los ejemplos se componen por partes para que este fichero no contenga los patrones.
const CODIGO = "sub-" + "M" + "07";
const CONTROL = "sub-" + "MC" + "12";
const RUTA = "/" + "Users" + "/alguien/datos";

function proyecto(ficheros: Record<string, string>): string {
  const raiz = Deno.makeTempDirSync();
  for (const [ruta, texto] of Object.entries(ficheros)) {
    const destino = join(raiz, ruta);
    Deno.mkdirSync(join(destino, ".."), { recursive: true });
    Deno.writeTextFileSync(destino, texto);
  }
  return raiz;
}

Deno.test("deja pasar un J4 que solo habla del registro sintético", () => {
  const raiz = proyecto({
    "j4-neuromind/j4-1-metodo/index.qmd": "Registro sub-SINT01, sesión ses-T1.\nRuta: motor/src/io/BrainVisionLoader.jl",
    "_freeze/j4-neuromind/j4-1-metodo/index/execute-results/html.json": '{"markdown": "31 canales, 500 Hz"}',
    "datos/sinteticos/mindem-mini/bids/sub-SINT01/x.vmrk": "Mk1=New Segment,,1,1,0",
  });
  try {
    assert.deepEqual(examinar(raiz), []);
    comprobar(raiz);
  } finally {
    Deno.removeSync(raiz, { recursive: true });
  }
});

Deno.test("bloquea un código de sujeto real en la fuente, en el freeze o en la web", () => {
  for (const ruta of ["j4-neuromind/j4-5/index.qmd", "_freeze/j4-neuromind/j4-5/html.json"]) {
    const raiz = proyecto({ [ruta]: `Resultado de ${CODIGO} en reposo` });
    try {
      assert.throws(() => comprobar(raiz), /Publicación bloqueada/);
      assert.equal(examinar(raiz)[0].patron, "código de sujeto real");
    } finally {
      Deno.removeSync(raiz, { recursive: true });
    }
  }
  const raiz = proyecto({ "j4-neuromind/index.qmd": "Portada" });
  const salida = proyecto({ "j4-neuromind/index.html": `<p>${CONTROL}</p>` });
  try {
    assert.throws(() => comprobar(raiz, salida), /Publicación bloqueada/);
  } finally {
    Deno.removeSync(raiz, { recursive: true });
    Deno.removeSync(salida, { recursive: true });
  }
});

Deno.test("bloquea rutas del equipo y la fecha de un registro", () => {
  assert.equal(examinarTexto(`leído de ${RUTA}`)[0].patron, "ruta absoluta de un usuario");
  assert.equal(examinarTexto("~/" + "Proyectos" + "/NeuroMIND/motor")[0].patron, "ruta del proyecto privado");
  assert.equal(
    examinarTexto("Mk1=New Segment,,1,1,0," + "2026" + "0102030405" + "000000")[0].patron,
    "marca de tiempo de BrainVision (fecha del registro)",
  );
});

Deno.test("no examina lo que queda fuera de J4", () => {
  const raiz = proyecto({ "j2-datos/j2-1-proyectos/index.qmd": `ejemplo de ruta ${RUTA}` });
  try {
    assert.deepEqual(examinar(raiz), []);
  } finally {
    Deno.removeSync(raiz, { recursive: true });
  }
});
