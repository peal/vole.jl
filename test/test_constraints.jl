# test_constraints.jl: Constraint type tests
# Ported from tst/constraints.tst

@testset "Constraints" begin
    S5 = GAP.Globals.SymmetricGroup(5)
    A5 = GAP.Globals.AlternatingGroup(5)

    # Types are AbstractConstraint subtypes
    @test stabilize([1,2,3], on_sets) isa Vole.AbstractConstraint
    @test transport([1,2], [3,4], on_sets) isa Vole.AbstractConstraint
    @test in_group(S5) isa Vole.AbstractConstraint
    @test normalize(A5) isa Vole.AbstractConstraint
    @test none() isa Vole.AbstractConstraint

    # Functional: stabilize a set
    G = find_group(S5, stabilize([1,2,3], on_sets))
    @test GAP.Globals.Order(G) == 12

    # Functional: transport
    p = find_representative(transport([1,2], [2,3], on_sets); points=5)
    @test !isnothing(p)

    # Functional: is_even gives alternating group
    @test GAP.Globals.Order(find_group(is_even(), 4)) == 12

    # Functional: none returns nothing for representative
    @test isnothing(find_representative(none(), 5))
end
