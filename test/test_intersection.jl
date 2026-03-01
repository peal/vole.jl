# test_intersection.jl: Intersection tests
# Ported from tst/intersect.tst, intersect-coset.tst
#
# Note: group intersection tests that require GapGroupRefiner are marked broken=true.

@testset "Intersection" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)
    A4 = GAP.Globals.AlternatingGroup(4)
    S4 = GAP.Globals.SymmetricGroup(4)

    @test GAP.Globals.Order(VoleFind.group(S5, S5)) == 120
    @test GAP.Globals.Order(VoleFind.group(S5, A5)) == 60
    @test GAP.Globals.Order(VoleFind.group(A4, S4)) == 12

    # Coset search
    g12 = GAP.Globals.PermList(GAP.GapObj([2,1,3,4]))
    g34 = GAP.Globals.PermList(GAP.GapObj([1,2,4,3]))
    K4  = GAP.Globals.Group(GAP.GapObj([g12, g34]))
    g123 = GAP.Globals.PermList(GAP.GapObj([2,3,1,4]))
    C1  = GAP.Globals.RightCoset(K4, g123)

    ret = VoleFind.coset(C1)
    @test !isnothing(ret)
    @test Bool(GAP.Globals.IsRightCoset(ret))

    # Wrapper: alias works
    @test Vole.Intersect == Vole.intersect
end
