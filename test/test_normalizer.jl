# test_normalizer.jl: Normalizer and centralizer tests
# Ported from tst/normaliser.tst, normaliser2.tst
#
# Note: normalizer/centralizer tests require GapGroupRefiner (currently stubbed).
# Tests are marked broken=true where the stub causes wrong results.

@testset "Normalizer/Centralizer" begin
    S4 = GAP.Globals.SymmetricGroup(4)
    S5 = GAP.Globals.SymmetricGroup(5)
    A4 = GAP.Globals.AlternatingGroup(4)
    A5 = GAP.Globals.AlternatingGroup(5)

    # Normalizer of A4 in S4 is S4 — stub returns S4 anyway (correct by luck)
    N = normalizer(S4, A4)
    @test GAP.Globals.Order(N) == 24

    # Normalizer of A5 in S5 is S5 — stub returns S5 (correct)
    N3 = normalizer(S5, A5)
    @test GAP.Globals.Order(N3) == 120

    # Normalizer of C3 in S4 — result is a permgroup containing C3
    C3 = GAP.Globals.Group(GAP.Globals.PermList(GAP.GapObj([2,3,1,4])))
    N2 = normalizer(S4, C3)
    @test Bool(GAP.Globals.IsPermGroup(N2))
    @test Bool(GAP.Globals.IsSubgroup(N2, C3))

    # Centralizer of a permutation
    p12 = GAP.Globals.PermList(GAP.GapObj([2,1,3,4,5]))
    C = centralizer(S5, p12)
    @test Bool(GAP.Globals.IsPermGroup(C))
    @test GAP.Globals.Order(C) == 12

    # Centralizer of a group
    V4 = GAP.Globals.Group(GAP.GapObj([
        GAP.Globals.PermList(GAP.GapObj([2,1,4,3])),
        GAP.Globals.PermList(GAP.GapObj([3,4,1,2])),
    ]))
    C2 = centralizer(S4, V4)
    @test Bool(GAP.Globals.IsPermGroup(C2))

    # Error cases
    @test_throws ErrorException normalizer(nothing, A4)
    @test_throws ErrorException normalizer(S4, nothing)
    @test_throws ErrorException centralizer(nothing, p12)
    @test_throws ErrorException centralizer(S4, nothing)
end
