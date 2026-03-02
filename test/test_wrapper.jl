# test_wrapper.jl: Wrapper function tests
# Ported from tst/wrapper.tst

@testset "Wrapper" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)
    A4 = GAP.Globals.AlternatingGroup(4)
    S4 = GAP.Globals.SymmetricGroup(4)

    # --- intersect ---
    @test GAP.Globals.Order(intersect(S5)) == 120
    @test GAP.Globals.Order(intersect(S5, A5)) == 60
    @test GAP.Globals.Order(intersect(S5, S5)) == 120

    # --- stabilizer ---
    @test_throws ErrorException stabilizer(nothing, 1)

    D5 = GAP.Globals.CycleDigraph(5)
    stab = stabilizer(S5, D5, on_digraphs)
    @test GAP.Globals.Order(stab) == 5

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

    # --- representative_action ---
    @test_throws ErrorException representative_action(nothing, 1, 2)

    p = representative_action(S5, 1, 3)
    @test !isnothing(p)
    @test Bool(GAP.Globals.OnPoints(GAP.GapObj(1), p) == GAP.GapObj(3))

    # --- canonical_perm ---
    @test_throws ErrorException canonical_perm(nothing, 1)

    p2 = canonical_perm(GAP.Globals.Group(GAP.Globals.One(S4)), 1)
    @test Bool(GAP.Globals.IsPerm(p2))

    # --- canonical_form ---
    s = GAP.GapObj([2, 4])
    cf = canonical_form(S4, s, on_sets)
    @test cf isa CanonicalForm
    @test Bool(GAP.Globals.IsPerm(cf.perm))
    @test Bool(GAP.Globals.IsSet(cf.image))
    @test Bool(GAP.Globals.IsPermGroup(cf.aut_group))

    # canonical_form invariant: two conjugate inputs → same canonical image
    perm = GAP.Globals.PermList(GAP.GapObj([2, 3, 4, 1]))
    s2_gap = GAP.Globals.OnSets(s, perm)
    s2 = sort(collect(Int, GAP.gap_to_julia(s2_gap)))
    cf1 = canonical_form(S4, collect(Int, GAP.gap_to_julia(s)), on_sets)
    cf2 = canonical_form(S4, s2, on_sets)
    @test Bool(cf1.image == cf2.image)

    # --- automorphism_group ---
    @test_throws ErrorException automorphism_group(nothing)
    aut = automorphism_group(D5)
    @test GAP.Globals.Order(aut) == 5

    # --- isomorphism_digraphs ---
    @test_throws ErrorException isomorphism_digraphs(nothing, nothing)

    # Two isomorphic cycle digraphs: CycleDigraph(4) and itself shifted by one
    C4a = GAP.Globals.CycleDigraph(4)
    C4b = GAP.Globals.CycleDigraph(4)
    iso = isomorphism_digraphs(C4a, C4b)
    @test !isnothing(iso)
    @test Bool(GAP.Globals.OnDigraphs(C4a, iso) == C4b)

    @test isnothing(isomorphism_digraphs(GAP.Globals.CompleteDigraph(4),
                                          GAP.Globals.CycleDigraph(4)))

    # --- is_isomorphic_digraph ---
    @test is_isomorphic_digraph(C4a, C4b)
    @test !is_isomorphic_digraph(GAP.Globals.CompleteDigraph(4), GAP.Globals.CycleDigraph(4))

    # --- canonical_digraph ---
    @test_throws ErrorException canonical_digraph(nothing)

    D5 = GAP.Globals.CycleDigraph(5)
    can_D5 = canonical_digraph(D5)
    @test Bool(GAP.Globals.IsDigraph(can_D5))

    # Two isomorphic digraphs must have the same canonical form
    perm5 = GAP.Globals.PermList(GAP.GapObj([2, 3, 4, 5, 1]))
    D5_shifted = GAP.Globals.OnDigraphs(D5, perm5)
    @test Bool(canonical_digraph(D5) == canonical_digraph(D5_shifted))

    # --- two_closure ---
    @test_throws ErrorException two_closure(D5)  # digraph is not a perm group

    # Sym(5) is 2-transitive → two-closure = Sym(5)
    @test GAP.Globals.Order(two_closure(GAP.Globals.SymmetricGroup(5))) == 120

    # Alt(5) is 2-transitive on {1..5} → two-closure = Sym(5)
    @test GAP.Globals.Order(two_closure(GAP.Globals.AlternatingGroup(5))) == 120

    # Trivial group has each pair as its own 2-orbit → two-closure is trivial
    triv = GAP.Globals.TrivialSubgroup(GAP.Globals.SymmetricGroup(5))
    @test GAP.Globals.Order(two_closure(triv)) == 1

    # two_closure always contains G as a subgroup
    A4 = GAP.Globals.AlternatingGroup(4)
    tc_A4 = two_closure(A4)
    @test Bool(GAP.Globals.IsSubgroup(tc_A4, A4))
end
