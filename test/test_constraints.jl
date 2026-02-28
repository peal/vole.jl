# test_constraints.jl: Constraint type tests
# Ported from tst/constraints.tst

@testset "Constraints" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)

    # stabilize
    c = Constraint.stabilize([1,2,3], :on_sets)
    @test c isa Constraint.VoleConstraint
    @test c.kind == :stabilize
    @test c.action == :on_sets
    @test c.is_group

    # transport
    c2 = Constraint.transport([1,2], [3,4], :on_sets)
    @test c2 isa Constraint.VoleConstraint
    @test c2.kind == :transport
    @test !c2.is_group

    # in_group
    c3 = Constraint.in_group(S5)
    @test c3.kind == :in_group
    @test c3.is_group

    # normalize
    c4 = Constraint.normalize(A5)
    @test c4.kind == :normalize
    @test c4.is_group

    # none
    c5 = Constraint.none()
    @test c5.is_empty

    # Constraint aliases
    @test Constraint.stabilise == Constraint.stabilize
    @test Constraint.normalise == Constraint.normalize

    # Functional: stabilize a set
    G = VoleFind.group(S5, Constraint.stabilize(GAP.GapObj([1,2,3]), :on_sets))
    @test GAP.Globals.Order(G) == 12  # Sym(3) x Sym(2) in S5... actually Sym([1,2,3]) x Sym([4,5]) = 6*2 = 12

    # Functional: transport
    p = VoleFind.representative(
        Constraint.transport(GAP.GapObj([1,2]), GAP.GapObj([2,3]), :on_sets);
        points=5)
    @test !isnothing(p)

    # Functional: is_even gives alternating group
    @test GAP.Globals.Order(VoleFind.group(Constraint.is_even(), 4)) == 12

    # Functional: none returns nothing for representative
    @test isnothing(VoleFind.representative(Constraint.none(), 5))
end
