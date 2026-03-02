# test_canonical.jl: Canonical form tests
# Ported from tst/canonical-grp.tst, canonical-set.tst, etc.

@testset "Canonical" begin
    S4 = GAP.Globals.SymmetricGroup(4)
    A4 = GAP.Globals.AlternatingGroup(4)
    S5 = GAP.Globals.SymmetricGroup(5)

    # Canonical of a set under S4
    set = GAP.GapObj([1, 3])
    p = VoleFind.canonical_perm(S4, Constraint.stabilize(set, :on_sets))
    @test Bool(GAP.Globals.IsPerm(p))
    # Canonical image: apply permutation to get canonical form
    canon_img = GAP.Globals.OnSets(set, p)
    @test Bool(GAP.Globals.IsSet(canon_img))

    # Canonical of a set-of-sets
    ss = GAP.GapObj([GAP.GapObj([1,2]), GAP.GapObj([3,4])])
    p2 = VoleFind.canonical_perm(S4, Constraint.stabilize(ss, :on_sets_sets))
    @test Bool(GAP.Globals.IsPerm(p2))

    # Normalize a group: canonical of A4 under S4
    ret = VoleFind.canonical(S4, Constraint.normalize(A4))
    @test !isnothing(ret.group)
    @test !isnothing(ret.canonical)
    @test Bool(GAP.Globals.IsPerm(ret.canonical))
    # Automorphism group of A4 under conjugation by S4 is S4 itself
    @test GAP.Globals.Order(ret.group) == 24

    # Canonical perm of 1 under trivial group is identity
    trivG = GAP.Globals.Group(GAP.Globals.One(S4))
    p3 = VoleFind.canonical_perm(trivG, Constraint.stabilize(1))
    @test Bool(GAP.Globals.IsOne(p3))

    # Canonical image (wrapper)
    s = GAP.GapObj([2,4])
    img = canonical_image(S4, s; action=:on_sets)
    @test Bool(GAP.Globals.IsSet(img))

    # Two calls with same input should give same canonical
    p_a = canonical_perm(S4, s; action=:on_sets)
    p_b = canonical_perm(S4, s; action=:on_sets)
    @test Bool(p_a == p_b)
end
