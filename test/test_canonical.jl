# test_canonical.jl: Canonical form tests
# Ported from tst/canonical-grp.tst, canonical-set.tst, etc.

@testset "Canonical" begin
    S4 = GAP.Globals.SymmetricGroup(4)
    A4 = GAP.Globals.AlternatingGroup(4)
    S5 = GAP.Globals.SymmetricGroup(5)

    # Canonical of a set under S4
    set = [1, 3]
    p = canonical_perm(S4, set, on_sets)
    @test Bool(GAP.Globals.IsPerm(p))
    # Canonical image: apply permutation to get canonical form
    canon_img = GAP.Globals.OnSets(GAP.GapObj(set), p)
    @test Bool(GAP.Globals.IsSet(canon_img))

    # Canonical of a set-of-sets
    ss = [[1,2], [3,4]]
    p2 = canonical_perm(S4, ss, on_sets_sets)
    @test Bool(GAP.Globals.IsPerm(p2))

    # Normalize a group: canonical of A4 under S4
    ret = VoleFind.canonical(S4, normalize(A4))
    @test !isnothing(ret.group)
    @test !isnothing(ret.canonical)
    @test Bool(GAP.Globals.IsPerm(ret.canonical))
    # Automorphism group of A4 under conjugation by S4 is S4 itself
    @test GAP.Globals.Order(ret.group) == 24

    # Canonical perm of 1 under trivial group is identity
    trivG = GAP.Globals.Group(GAP.Globals.One(S4))
    p3 = canonical_perm(trivG, 1)
    @test Bool(GAP.Globals.IsOne(p3))

    # Canonical image (wrapper)
    s = [2, 4]
    img = canonical_image(S4, s, on_sets)
    @test Bool(GAP.Globals.IsSet(img))

    # Two calls with same input should give same canonical
    p_a = canonical_perm(S4, s, on_sets)
    p_b = canonical_perm(S4, s, on_sets)
    @test Bool(p_a == p_b)

    # CanonicalForm bundles perm + image + aut_group
    cf = canonical_form(S4, s, on_sets)
    @test cf isa CanonicalForm
    @test Bool(cf.perm == p_a)
    @test Bool(GAP.Globals.IsPermGroup(cf.aut_group))
end
