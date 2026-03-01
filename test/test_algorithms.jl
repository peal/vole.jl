# test_algorithms.jl: Algorithm correctness tests
# Ported from tst/vole02.tst – tst/vole08.tst

@testset "Algorithm correctness" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)
    S4 = GAP.Globals.SymmetricGroup(4)
    A4 = GAP.Globals.AlternatingGroup(4)

    # Set stabilizer orders
    # Stab({1,2}) in S4 = Sym({1,2}) x Sym({3,4}) = 2*2 = 4
    # Stab({1,2,3}) in S5 = Sym({1,2,3}) x Sym({4,5}) = 6*2 = 12
    for (set, expected_order, n) in [
        ([1,2],   4,  4),   # Sym([1,2]) x Sym([3,4]) in S4 = 2*2 = 4
        ([1,2,3], 12, 5),   # Sym([1,2,3]) x Sym([4,5]) in S5 = 6*2 = 12
        ([],      24, 4),   # Sym([1..4]) (no constraint)
    ]
        G = VoleFind.group(
            VoleRefiner.in_symmetric_group(n),
            isempty(set) ? VoleRefiner.in_symmetric_group(n) :
                VoleRefiner.set_stab(set))
        @test GAP.Globals.Order(G) == expected_order
    end

    @test GAP.Globals.Order(VoleFind.group(
        VoleRefiner.set_stab([1,2]),
        VoleRefiner.in_symmetric_group(4))) == 4

    @test GAP.Globals.Order(VoleFind.group(
        VoleRefiner.set_stab([1,2,3]),
        VoleRefiner.in_symmetric_group(5))) == 12

    # Tuple stabilizer
    @test GAP.Globals.Order(VoleFind.group(
        VoleRefiner.tuple_stab([1,2]),
        VoleRefiner.in_symmetric_group(4))) == 2

    # Set transporter
    p = VoleFind.representative(
        VoleRefiner.set_transporter([1,2], [2,3]);
        points=4)
    @test !isnothing(p)
    @test Bool(GAP.Globals.OnSets(GAP.GapObj([1,2]), p) == GAP.GapObj([2,3]))

    # Digraph stabilizer: cycle digraph automorphisms
    C4 = GAP.Globals.CycleDigraph(4)
    edges = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(C4)]
    G_aut = VoleFind.group(
        VoleRefiner.digraph_stab(edges),
        VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G_aut) == 4  # Z/4Z

    # Digraph transporter: isomorphism between two cycle digraphs
    C5 = GAP.Globals.CycleDigraph(5)
    edges5 = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(C5)]
    p2 = VoleFind.representative(
        VoleRefiner.digraph_transporter(edges5, edges5);
        points=5)
    @test !isnothing(p2)
    @test Bool(GAP.Globals.OnDigraphs(C5, p2) == C5)

    # Set-of-sets stabilizer
    ss = [[1,2], [3,4]]
    G_ss = VoleFind.group(
        VoleRefiner.set_set_stab(ss),
        VoleRefiner.in_symmetric_group(4))
    @test GAP.Globals.Order(G_ss) == 8  # Dihedral group of order 8?
    # Actually: fixes {{1,2},{3,4}}: can swap 1↔2, 3↔4, or swap the pairs.
    # = (Z/2 x Z/2) ⋊ Z/2 = D4 of order 8

    # Subgroup intersection: requires GapGroupRefiner to be implemented (currently stubbed)
    G1 = GAP.Globals.Group(GAP.GapObj([
        GAP.Globals.PermList(GAP.GapObj([2,1,3,4,5])),
        GAP.Globals.PermList(GAP.GapObj([1,2,3,5,4])),
    ]))
    G2 = GAP.Globals.Group(GAP.GapObj([
        GAP.Globals.PermList(GAP.GapObj([2,3,4,5,1])),
    ]))
    inter = VoleFind.group(G1, G2)
    @test Bool(GAP.Globals.IsSubgroup(G1, inter))
    @test Bool(GAP.Globals.IsSubgroup(G2, inter))

    # Correctness: result equals GAP's Intersection
    gap_inter = GAP.Globals.Intersection(G1, G2)
    @test GAP.Globals.Order(inter) == GAP.Globals.Order(gap_inter)
end
