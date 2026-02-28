# test_intersection.jl: Intersection tests
# Ported from tst/intersect.tst, intersect-coset.tst

@testset "Intersection" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)
    A4 = GAP.Globals.AlternatingGroup(4)
    S4 = GAP.Globals.SymmetricGroup(4)

    # Group intersection
    @test GAP.Globals.Order(VoleFind.group(S5, A5)) == 60
    @test GAP.Globals.Order(VoleFind.group(A4, S4)) == 12
    @test GAP.Globals.Order(VoleFind.group(S5, S5)) == 120

    # Coset intersection (non-empty)
    g12 = GAP.Globals.PermList(GAP.GapObj([2,1,3,4]))
    g34 = GAP.Globals.PermList(GAP.GapObj([1,2,4,3]))
    K4  = GAP.Globals.Group(GAP.GapObj([g12, g34]))
    g123 = GAP.Globals.PermList(GAP.GapObj([2,3,1,4]))
    C1  = GAP.Globals.RightCoset(K4, g123)

    ret = VoleFind.coset(C1)
    @test !isnothing(ret)
    @test Bool(GAP.Globals.IsRightCoset(ret))

    # Group ∩ Coset may be empty
    g12_perm = GAP.Globals.PermList(GAP.GapObj([2,1,3,4]))
    C2 = GAP.Globals.RightCoset(A4, g12_perm)
    # A4 ∩ (A4 * (1,2)) is empty since (1,2) is odd
    ret2 = VoleFind.coset(A4, C2)
    @test isnothing(ret2)

    # Wrapper: intersect groups
    @test GAP.Globals.Order(intersect(S5, A5)) == 60

    # Wrapper: intersect group and coset
    ret3 = intersect(A4, C2)
    # Should return [] (empty list) for empty intersection
    @test ret3 isa GAP.GapObj

    # intersect with list argument
    @test GAP.Globals.Order(intersect([S5, A5])) == 60
end
