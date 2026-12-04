# J4.1 · Tu turno: ¿quién llama a esta rutina?
#
# Este fichero es tuyo. Cárgalo con Revise para que se recargue al guardar:
#   using Revise
#   includet("j4-neuromind/j4-1-metodo/practica/quien_llama.jl")
#   include("j4-neuromind/j4-1-metodo/practica/test_quien_llama.jl")

"""
    quien_llama(arbol, id) -> Vector{String}

Identificadores, ordenados y sin repetir, de las rutinas de `arbol` que llaman a `id`.

`arbol` es el diccionario de `j4-neuromind/arbol.json`: su clave `"nodos"` es un vector
de rutinas, cada una con `"id"` (p. ej. `"nucleo::stage_load"`) y `"llama"` (los
identificadores de las rutinas a las que llama).

Devuelve un vector vacío si nadie la llama, y lanza `ArgumentError` si `id` no es el
identificador de ningún nodo del árbol.
"""
function quien_llama(arbol, id)
    error("Tu turno: escribe quien_llama en practica/quien_llama.jl")
end
