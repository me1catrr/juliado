-- =============================================================================
-- progreso.lua: inserta en línea, solo en las páginas que los usan:
--   recursos/js/progreso.js   si hay pie de sesión (.sesion-pie), portada «Hoy»
--                             (.hoy-sesiones) o lista de progreso (.mi-progreso);
--   recursos/js/necesidad.js  si hay buscador «Resolver una necesidad» (.necesidad) o el
--                             de la página de recetas (.buscador-recetas).
-- Solo actúa en HTML.
-- =============================================================================

local usa = {}
local clases = { ["sesion-pie"] = "progreso", ["hoy-sesiones"] = "progreso",
                 ["mi-progreso"] = "progreso", ["necesidad"] = "necesidad",
                 ["buscador-recetas"] = "necesidad" }

local function es_html()
  return FORMAT == "html" or (FORMAT ~= nil and FORMAT:match("^html") ~= nil)
end

local function ruta_js(nombre)
  local base
  if quarto and quarto.project and quarto.project.directory then
    base = quarto.project.directory
  else
    local script = PANDOC_SCRIPT_FILE or "scripts/progreso.lua"
    base = (script:match("^(.*)[/\\]scripts[/\\][^/\\]+$")) or "."
  end
  return base .. "/recursos/js/" .. nombre .. ".js"
end

local function Div(el)
  for _, c in ipairs(el.classes) do
    if clases[c] then usa[clases[c]] = true end
  end
  return nil
end

local function Pandoc(doc)
  if not es_html() then return nil end
  for _, nombre in ipairs({ "progreso", "necesidad" }) do
    if usa[nombre] then
      local f = io.open(ruta_js(nombre), "r")
      if f == nil then
        io.stderr:write("AVISO progreso.lua: no encuentro " .. ruta_js(nombre) .. "\n")
      else
        local js = f:read("*a")
        f:close()
        quarto.doc.include_text("after-body", "<script>\n" .. js .. "\n</script>")
      end
    end
  end
  return nil
end

return { { Div = Div }, { Pandoc = Pandoc } }
