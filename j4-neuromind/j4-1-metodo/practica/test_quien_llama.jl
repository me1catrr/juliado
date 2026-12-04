# Tests de `quien_llama` (J4.1). Se lanzan desde la raíz de JuliaDo, después de cargar
# la función:
#   include("j4-neuromind/j4-1-metodo/practica/test_quien_llama.jl")
using Test, JSON

# Oráculo: un árbol tan pequeño que la respuesta se obtiene contando.
#
#   tronco ─┬─ carga ─── lee
#           └─ filtra ─┬─ lee
#                      └─ filtra   (recursiva)
#   suelta   (nadie la llama)
const ARBOL_MINI = Dict("nodos" => [
    Dict("id" => "nucleo::tronco", "llama" => ["nucleo::carga", "nucleo::filtra"]),
    Dict("id" => "nucleo::carga",  "llama" => ["nucleo::lee"]),
    Dict("id" => "nucleo::filtra", "llama" => ["nucleo::lee", "nucleo::filtra"]),
    Dict("id" => "nucleo::lee",    "llama" => String[]),
    Dict("id" => "nucleo::suelta", "llama" => String[]),
])

@testset "quien_llama" begin
    @testset "árbol de cinco nodos" begin
        @test quien_llama(ARBOL_MINI, "nucleo::lee") == ["nucleo::carga", "nucleo::filtra"]
        @test quien_llama(ARBOL_MINI, "nucleo::carga") == ["nucleo::tronco"]
        @test quien_llama(ARBOL_MINI, "nucleo::tronco") == String[]
        @test quien_llama(ARBOL_MINI, "nucleo::suelta") == String[]
        # Una rutina recursiva se llama a sí misma: ella también cuenta.
        @test quien_llama(ARBOL_MINI, "nucleo::filtra") == ["nucleo::filtra", "nucleo::tronco"]
        @test quien_llama(ARBOL_MINI, "nucleo::lee") isa Vector{String}
        @test_throws ArgumentError quien_llama(ARBOL_MINI, "nucleo::no_existe")
    end

    @testset "sin repetidos aunque se la llame dos veces" begin
        doble = Dict("nodos" => [
            Dict("id" => "a", "llama" => ["b", "b"]),
            Dict("id" => "b", "llama" => String[]),
        ])
        @test quien_llama(doble, "b") == ["a"]
    end

    # El árbol real. Los valores corresponden al motor en el commit que indica la
    # cabecera de la unidad (campo `motor:`); si el motor cambia, pueden cambiar.
    @testset "árbol del motor" begin
        arbol = JSON.parsefile(joinpath(@__DIR__, "..", "..", "arbol.json"))
        @test quien_llama(arbol, "nucleo::validate_channels") == ["nucleo::stage_load"]
        @test quien_llama(arbol, "nucleo::load_eeg_brainvision") ==
              ["nucleo::load_single_subject", "script:exportar_carga::exportar"]
        @test length(quien_llama(arbol, "nucleo::_filt")) == 7

        # Propiedad, independiente de cualquier valor apuntado a mano: si A llama a B,
        # entonces A está entre quienes llaman a B.
        ids = Set(n["id"] for n in arbol["nodos"])
        @test all(n["id"] in quien_llama(arbol, b)
                  for n in arbol["nodos"][1:40] for b in n["llama"] if b in ids)
    end
end
