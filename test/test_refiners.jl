# test_refiners.jl: VoleRefiner tests
# Ported from tst/refiners.tst and related files

@testset "VoleRefiner" begin
    # in_symmetric_group
    r = VoleRefiner.in_symmetric_group([1,2,3])
    @test r isa _VoleRefiner
    @test r.largest_required_point == 3
    @test r.largest_moved_point == 3
    @test r.is_group_constraint

    r2 = VoleRefiner.in_symmetric_group(5)
    @test r2.largest_required_point == 5
    @test r2.largest_moved_point == 5

    # set_stab
    r = VoleRefiner.set_stab([2,3,4])
    @test r isa _VoleRefiner
    @test r.largest_required_point == 4
    @test isnothing(r.largest_moved_point)
    @test r.is_group_constraint
    @test haskey(r.con, "SetStab")

    # tuple_stab
    r = VoleRefiner.tuple_stab([1,3,5])
    @test haskey(r.con, "TupleStab")
    @test r.largest_required_point == 5

    # digraph_stab
    edges = [[2,3], [1], [1]]
    r = VoleRefiner.digraph_stab(edges)
    @test haskey(r.con, "DigraphStab")
    @test r.largest_required_point == 3

    # set_transporter
    r = VoleRefiner.set_transporter([1,2], [3,4])
    @test haskey(r.con, "SetTransport")
    @test !r.is_group_constraint
    @test r.largest_required_point == 4

    # tuple_transporter
    r = VoleRefiner.tuple_transporter([1,2,3], [4,5,6])
    @test haskey(r.con, "TupleTransport")
    @test r.largest_required_point == 6

    # digraph_transporter
    r = VoleRefiner.digraph_transporter([[2],[1]], [[2],[1]])
    @test haskey(r.con, "DigraphTransport")

    # Functional: use refiners directly in VoleFind
    G = VoleFind.group(VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G) == 24

    G2 = VoleFind.group(VoleRefiner.set_stab([1,2]), VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G2) == 4  # Sym([1,2]) x Sym([3,4]) restricted to fixes S12 -- actually just Sym([1,2]) x ... let me compute: fixes {1,2} as a set, inside Sym(4): 2*2=4? no... this is Sym({1,2}) x Sym({3,4}) = 2*2=4. Yes.

    @test GAP.Globals.Order(VoleFind.group(VoleRefiner.in_symmetric_group([2,3,4]))) ==
          GAP.Globals.Order(GAP.Globals.SymmetricGroup(GAP.GapObj([2,3,4])))

    # Transporter: should return fail if source ≠ image (unless they're isomorphic sets)
    p = VoleFind.representative(VoleRefiner.set_transporter([1,2], [3,4]); points=4)
    @test !isnothing(p)
    @test Bool(GAP.Globals.OnSets(GAP.GapObj([1,2]), p) == GAP.GapObj([3,4]))
end
