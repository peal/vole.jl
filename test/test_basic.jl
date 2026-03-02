# test_basic.jl: Basic functionality tests
# Ported from tst/basic.tst

@testset "Basic" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)
    A4 = GAP.Globals.AlternatingGroup(4)
    A6 = GAP.Globals.AlternatingGroup(6)
    A20 = GAP.Globals.AlternatingGroup(20)

    # --- InSymmetricGroup ---
    @test GAP.Globals.Order(find_group(VoleRefiner.in_symmetric_group([2,3,4]))) ==
          GAP.Globals.Order(GAP.Globals.SymmetricGroup(GAP.GapObj([2,3,4])))

    @test GAP.Globals.Order(find_group(VoleRefiner.in_symmetric_group([2,4,8,6]))) ==
          GAP.Globals.Order(GAP.Globals.SymmetricGroup(GAP.GapObj([2,4,6,8])))

    @test Bool(GAP.Globals.IsTrivial(find_group(VoleRefiner.in_symmetric_group(Int[]))))

    # --- IsEven / IsOdd ---
    @test GAP.Globals.Order(find_group(is_even(), 6)) ==
          GAP.Globals.Order(A6)

    @test GAP.Globals.SignPerm(find_representative(is_odd(), 6)) == -1

    @test isnothing(find_representative(is_odd(), A6))

    @test GAP.Globals.Order(find_group(A20)) == GAP.Globals.Order(A20)

    # --- Digraph stabilizer ---
    D = GAP.Globals.CycleDigraph(5)
    con_stab  = stabilize(D, on_digraphs)
    con_trans = transport(D, D, on_digraphs)

    p = find_representative(con_stab)
    @test !isnothing(p)
    @test Bool(GAP.Globals.OnDigraphs(D, p) == D)

    p2 = find_representative(con_trans)
    @test !isnothing(p2)
    @test Bool(GAP.Globals.OnDigraphs(D, p2) == D)

    # --- LargestMovedPoint constraint ---
    @test Bool(GAP.Globals.IsTrivial(find_group(largest_moved_point(0))))
    @test Bool(GAP.Globals.IsTrivial(find_group(largest_moved_point(1))))

    # --- Tuple transport ---
    p3 = find_representative(transport([2,3,4,5], [1,3,5,4], on_tuples); points=5)
    @test !isnothing(p3)
    @test Bool(GAP.Globals.OnTuples(GAP.GapObj([2,3,4,5]), p3) == GAP.GapObj([1,3,5,4]))

    p4 = find_representative(transport([2,3,4], [1,4,5], on_tuples); points=5)
    @test !isnothing(p4)
    @test Bool(GAP.Globals.OnSets(GAP.GapObj([2,3,4]), p4) == GAP.GapObj([1,4,5]))
end
