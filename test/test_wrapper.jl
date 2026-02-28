# test_wrapper.jl: Wrapper function tests
# Ported from tst/wrapper.tst

@testset "Wrapper" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)
    A4 = GAP.Globals.AlternatingGroup(4)
    S4 = GAP.Globals.SymmetricGroup(4)

    # --- intersect ---
    @test_throws ErrorException intersect()
    @test_throws ErrorException intersect(nothing)

    @test GAP.Globals.Order(intersect(S5)) == 120
    @test GAP.Globals.Order(intersect(S5, A5)) == 60
    @test GAP.Globals.Order(intersect([S5, A5])) == 60

    # Intersection of group and coset (empty result)
    coset_12 = GAP.Globals.RightCoset(A4, GAP.Globals.PermList(GAP.GapObj([2,1,3,4])))
    result = intersect(A4, coset_12)
    @test result isa GAP.GapObj
    # Should return [] (empty) or nothing if no intersection

    # --- stabilizer ---
    @test_throws ErrorException Vole.stabilizer(nothing, 1)

    D5 = GAP.Globals.CycleDigraph(5)
    stab = stabilizer(A5, D5; action=:on_digraphs)
    @test GAP.Globals.Order(stab) == 5
    @test Bool(GAP.Globals.Parent(stab) == A5)

    # --- normalizer ---
    @test_throws ErrorException normalizer(nothing, A4)
    @test_throws ErrorException normalizer(S4, nothing)

    norm = normalizer(S4, A4)
    @test GAP.Globals.Order(norm) == 24  # Normalizer of A4 in S4 is S4

    # --- centralizer ---
    @test_throws ErrorException centralizer(nothing, A4)
    @test_throws ErrorException centralizer(S4, nothing)

    cent = centralizer(S4, GAP.Globals.PermList(GAP.GapObj([2,1,3,4])))
    @test !isnothing(cent)
    @test Bool(GAP.Globals.IsPermGroup(cent))

    # --- is_conjugate ---
    @test_throws ErrorException is_conjugate(nothing, nothing, nothing)
    @test is_conjugate(A4, GAP.Globals.PermList(GAP.GapObj([1,2,4,3])),
                           GAP.Globals.PermList(GAP.GapObj([1,3,2,4])))

    # --- representative_action ---
    @test_throws ErrorException representative_action(nothing, 1, 2)

    p = representative_action(S5, 1, 3)
    @test !isnothing(p)
    @test Bool(GAP.Globals.OnPoints(1, p) == 3)

    @test isnothing(representative_action(A4, 1, 2))  # if fixed-point structure differs

    # --- canonical_perm ---
    @test_throws ErrorException canonical_perm(nothing, 1)

    p = canonical_perm(GAP.Globals.Group(GAP.Globals.One(S4)), 1)
    @test Bool(GAP.Globals.IsPerm(p))

    # --- automorphism_group ---
    @test_throws ErrorException automorphism_group(nothing)
    aut = automorphism_group(D5)
    @test GAP.Globals.Order(aut) == 5

    # --- isomorphism_digraphs ---
    @test_throws ErrorException isomorphism_digraphs(nothing, nothing)

    D4_cycle = GAP.Globals.Digraph(GAP.GapObj([[4], [3], [1], [2]]))
    iso = isomorphism_digraphs(D4_cycle, GAP.Globals.CycleDigraph(4))
    @test !isnothing(iso)
    @test Bool(GAP.Globals.OnDigraphs(D4_cycle, iso) == GAP.Globals.CycleDigraph(4))

    @test isnothing(isomorphism_digraphs(GAP.Globals.CompleteDigraph(4),
                                          GAP.Globals.CycleDigraph(4)))

    # --- is_isomorphic_digraph ---
    @test is_isomorphic_digraph(D4_cycle, GAP.Globals.CycleDigraph(4))
    @test !is_isomorphic_digraph(GAP.Globals.CompleteDigraph(4), GAP.Globals.CycleDigraph(4))
end
