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

@testset "OnPermuted" begin
    S3 = GAP.Globals.SymmetricGroup(3)
    S4 = GAP.Globals.SymmetricGroup(4)

    # Stabilizer: [1,2,1] in S3 — only (1 3) fixes it, so order 2
    stab = stabilizer(S3, [1, 2, 1], on_permuted)
    @test GAP.Globals.Order(stab) == 2

    # Compare stabilizer to GAP's Stabilizer (list length must equal group degree)
    for list in [[1,2,1,2], [1,1,2,2], [1,2,3,1], [1,2,3,4]]
        stab_vole = stabilizer(S4, list, on_permuted)
        stab_gap  = GAP.Globals.Stabilizer(S4, GAP.GapObj(list), GAP.Globals.Permuted)
        @test GAP.Globals.Order(stab_vole) == GAP.Globals.Order(stab_gap)
    end

    # Transport: [1,2,1] → [1,1,2] should succeed
    rep = VoleFind.representative(transport([1,2,1], [1,1,2], on_permuted), in_group(S3))
    @test !isnothing(rep)
    img = collect(Int, GAP.gap_to_julia(GAP.Globals.Permuted(GAP.GapObj([1,2,1]), rep)))
    @test img == [1,1,2]

    # Transport: different multisets — must fail
    rep2 = VoleFind.representative(transport([1,2,1], [1,2,2], on_permuted), in_group(S3))
    @test isnothing(rep2)

    # Canonical perm is deterministic
    list = [3, 1, 2, 1]
    p1 = canonical_perm(S4, list, on_permuted)
    p2 = canonical_perm(S4, list, on_permuted)
    @test Bool(GAP.Globals.IsPerm(p1))
    @test Bool(p1 == p2)

    # Canonical image: applying the canonical perm gives the canonical representative,
    # which must itself have a trivial canonical perm (identity or equivalent)
    canon_img = collect(Int, GAP.gap_to_julia(GAP.Globals.Permuted(GAP.GapObj(list), p1)))
    p3 = canonical_perm(S4, canon_img, on_permuted)
    img1 = collect(Int, GAP.gap_to_julia(GAP.Globals.Permuted(GAP.GapObj(list), p1)))
    img2 = collect(Int, GAP.gap_to_julia(GAP.Globals.Permuted(GAP.GapObj(canon_img), p3)))
    @test img1 == img2  # both give the same canonical image
end
