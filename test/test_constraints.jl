# test_constraints.jl: Constraint type tests
# Ported from tst/constraints.tst

@testset "Constraints" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)

    # Types are AbstractConstraint subtypes
    @test Constraint.stabilize([1,2,3], :on_sets) isa Vole.AbstractConstraint
    @test Constraint.transport([1,2], [3,4], :on_sets) isa Vole.AbstractConstraint
    @test Constraint.in_group(S5) isa Vole.AbstractConstraint
    @test Constraint.normalize(A5) isa Vole.AbstractConstraint
    @test Constraint.none() isa Vole.AbstractConstraint

    # Constraint aliases
    @test Constraint.stabilise == Constraint.stabilize
    @test Constraint.normalise == Constraint.normalize

    # Functional: stabilize a set
    G = VoleFind.group(S5, Constraint.stabilize(GAP.GapObj([1,2,3]), :on_sets))
    @test GAP.Globals.Order(G) == 12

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
