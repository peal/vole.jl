# Vole.jl test runner
using Test
using GAP
using Vole

# Load required GAP packages
GAP.Packages.load("digraphs")

@testset "Vole.jl" begin
    include("test_basic.jl")
    include("test_interface.jl")
    include("test_constraints.jl")
    include("test_refiners.jl")
    include("test_wrapper.jl")
    include("test_canonical.jl")
    include("test_intersection.jl")
    include("test_normalizer.jl")
    include("test_algorithms.jl")
    include("test_random.jl")
end
