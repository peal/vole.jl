# test_interface.jl: Native interface tests
# Ported from tst/interface.tst

@testset "VoleFind interface" begin

    # --- VoleFind.representative ---
    @test_throws ErrorException VoleFind.representative()

    p = VoleFind.representative(1; points=6)
    @test !isnothing(p)
    @test Bool(GAP.Globals.IsPerm(p))

    # --- VoleFind.group ---
    @test_throws ErrorException VoleFind.group()

    # --- VoleFind.coset ---
    @test_throws ErrorException VoleFind.coset()

    G12 = GAP.Globals.Group(GAP.GapObj([
        GAP.Globals.PermList(GAP.GapObj([2,1,3,4])),
        GAP.Globals.PermList(GAP.GapObj([1,2,4,3])),
        GAP.Globals.PermList(GAP.GapObj([2,1,4,3])),
    ]))  # Klein 4-group acting on {1,2,3,4}

    p123 = GAP.Globals.PermList(GAP.GapObj([2,3,1,4]))
    coset_obj = GAP.Globals.Group(GAP.GapObj([
        GAP.Globals.PermList(GAP.GapObj([2,1,3,4])),
        GAP.Globals.PermList(GAP.GapObj([1,2,4,3])),
    ]))

    # Coset that exists
    C = GAP.Globals.RightCoset(
        GAP.Globals.Group(GAP.GapObj([
            GAP.Globals.PermList(GAP.GapObj([2,1,3,4])),
            GAP.Globals.PermList(GAP.GapObj([1,2,4,3])),
            GAP.Globals.PermList(GAP.GapObj([2,1,4,3])),
        ])),
        GAP.Globals.PermList(GAP.GapObj([2,3,1,4])))
    result = VoleFind.coset(C)
    @test !isnothing(result)
    @test Bool(GAP.Globals.IsRightCoset(result))

    # --- VoleFind.canonical ---
    @test_throws ErrorException VoleFind.canonical(GAP.Globals.Group(GAP.Globals.One(GAP.Globals.SymmetricGroup(1))))
    @test_throws ErrorException VoleFind.canonical(nothing, stabilize(1))

    S4 = GAP.Globals.SymmetricGroup(4)
    A4 = GAP.Globals.AlternatingGroup(4)
    ret = VoleFind.canonical(S4, normalize(A4))
    @test !isnothing(ret.group)
    @test !isnothing(ret.canonical)
    @test GAP.Globals.Order(ret.group) == GAP.Globals.Order(S4)

    # --- Top-level find_* aliases ---
    @test find_group === VoleFind.group
    @test find_representative === VoleFind.representative
    @test find_coset === VoleFind.coset
end
