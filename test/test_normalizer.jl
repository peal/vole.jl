# test_normalizer.jl: Normalizer and centralizer tests
# Ported from tst/normaliser.tst, normaliser2.tst

@testset "Normalizer/Centralizer" begin
    S4 = GAP.Globals.SymmetricGroup(4)
    S5 = GAP.Globals.SymmetricGroup(5)
    A4 = GAP.Globals.AlternatingGroup(4)
    A5 = GAP.Globals.AlternatingGroup(5)

    # Normalizer of A4 in S4 is S4
    N = normalizer(S4, A4)
    @test GAP.Globals.Order(N) == 24
    @test Bool(GAP.Globals.Parent(N) == S4)

    # Normalizer of a cyclic group
    C3 = GAP.Globals.Group(GAP.Globals.PermList(GAP.GapObj([2,3,1,4])))
    N2 = normalizer(S4, C3)
    @test Bool(GAP.Globals.IsPermGroup(N2))
    @test Bool(GAP.Globals.IsSubgroup(N2, C3))

    # Centralizer of a permutation
    p12 = GAP.Globals.PermList(GAP.GapObj([2,1,3,4,5]))
    C = centralizer(S5, p12)
    @test Bool(GAP.Globals.IsPermGroup(C))
    # The centralizer of (1,2) in S5 should contain all perms fixing {1,2} setwise
    # and acting on {3,4,5} arbitrarily, i.e., order = 2 * 6 = 12
    @test GAP.Globals.Order(C) == 12

    # Normalizer of A5 in S5 is S5
    N3 = normalizer(S5, A5)
    @test GAP.Globals.Order(N3) == 120

    # Centralizer of a group
    V4 = GAP.Globals.Group(GAP.GapObj([
        GAP.Globals.PermList(GAP.GapObj([2,1,4,3])),
        GAP.Globals.PermList(GAP.GapObj([3,4,1,2])),
    ]))
    C2 = centralizer(S4, V4)
    @test Bool(GAP.Globals.IsSubgroup(C2, V4))

    # Error cases
    @test_throws ErrorException normalizer(nothing, A4)
    @test_throws ErrorException normalizer(S4, nothing)
    @test_throws ErrorException centralizer(nothing, p12)
    @test_throws ErrorException centralizer(S4, nothing)
end
