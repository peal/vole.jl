# test_refiners.jl: VoleRefiner tests
# Ported from tst/refiners.tst and related files

@testset "VoleRefiner" begin
    # All refiners are AbstractRefiner subtypes
    @test VoleRefiner.in_symmetric_group([1,2,3]) isa Vole.AbstractRefiner
    @test VoleRefiner.in_symmetric_group(5) isa Vole.AbstractRefiner
    @test VoleRefiner.set_stab([2,3,4]) isa Vole.AbstractRefiner
    @test VoleRefiner.tuple_stab([1,3,5]) isa Vole.AbstractRefiner
    @test VoleRefiner.digraph_stab([[2,3],[1],[1]]) isa Vole.AbstractRefiner
    @test VoleRefiner.set_transporter([1,2], [3,4]) isa Vole.AbstractRefiner
    @test VoleRefiner.tuple_transporter([1,2,3], [4,5,6]) isa Vole.AbstractRefiner
    @test VoleRefiner.digraph_transporter([[2],[1]], [[2],[1]]) isa Vole.AbstractRefiner

    # Functional: use refiners directly in VoleFind
    G = VoleFind.group(VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G) == 24

    G2 = VoleFind.group(VoleRefiner.set_stab([1,2]), VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G2) == 4

    @test GAP.Globals.Order(VoleFind.group(VoleRefiner.in_symmetric_group([2,3,4]))) ==
          GAP.Globals.Order(GAP.Globals.SymmetricGroup(GAP.GapObj([2,3,4])))

    # Transporter should return a permutation mapping source to target
    p = VoleFind.representative(VoleRefiner.set_transporter([1,2], [3,4]); points=4)
    @test !isnothing(p)
    @test Bool(GAP.Globals.OnSets(GAP.GapObj([1,2]), p) == GAP.GapObj([3,4]))

    # Tuple stabilizer
    G3 = VoleFind.group(VoleRefiner.tuple_stab([1,2]), VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G3) == 2  # only id and (3,4)

    # Set-of-sets stabilizer
    G4 = VoleFind.group(VoleRefiner.set_set_stab([[1,2],[3,4]]), VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G4) == 8

    # Digraph transporter
    r = VoleRefiner.digraph_transporter([[2],[1]], [[2],[1]])
    @test r isa Vole.AbstractRefiner
end
