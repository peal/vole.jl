# Vole.jl: Native interface (VoleFind functions)
# Ported from gap/interface.gi

using GAP

"""
    VoleFind

The native Vole interface. Functions find permutations satisfying constraints.

## Usage
```julia
# Find a representative permutation
VoleFind.representative(Constraint.stabilize([1,2,3], :on_sets))

# Find a group
VoleFind.group(G, Constraint.stabilize([1,2], :on_sets))

# Find a coset
VoleFind.coset(G, Constraint.transport([1,2], [3,4], :on_sets))

# Find canonical form
VoleFind.canonical(G, Constraint.normalize(H))
```
"""
module VoleFind

using ..Vole: _process_constraints, _get_bounds, _VoleRefiner, _GapGroupRefiner,
              _group_solve, _coset_solve, _coset_single_solve, _canonical_solve,
              _perm_to_gap_obj, GAP

"""
    representative(args...; points=nothing) -> GAP.GapObj or nothing

Find a permutation satisfying the given constraints, or `nothing` if none exists.

Ported from `VoleFind.Representative` in GAP.
"""
function representative(args...; points::Union{Int,Nothing}=nothing)
    if isempty(args)
        error("VoleFind.representative: At least one argument must be given")
    end

    arglist = collect(args)
    if !isnothing(points)
        push!(arglist, points)
    end

    processed = _process_constraints(arglist)
    if processed.is_known_empty
        return nothing
    end

    constraints = processed.refiners
    bounds = _get_bounds(constraints, points, true)

    search_points = if isnothing(bounds.max)
        isnothing(bounds.min) ? 2 : bounds.min
    else
        min(bounds.min, bounds.max)
    end

    ret = _coset_single_solve(search_points, constraints)

    if !isnothing(ret.sol)
        return _perm_to_gap_obj(ret.sol)
    else
        return nothing
    end
end
rep = representative
Representative = representative
Rep = representative

"""
    group(args...; points=nothing) -> GAP.GapObj

Find the group of permutations satisfying the given (group) constraints.

Ported from `VoleFind.Group` in GAP.
"""
function group(args...; points::Union{Int,Nothing}=nothing)
    if isempty(args)
        error("VoleFind.group: At least one argument must be given")
    end

    arglist = collect(args)
    if !isnothing(points)
        push!(arglist, points)
    end

    processed = _process_constraints(arglist)
    if !processed.is_group
        error("VoleFind.group: constraints are not all groups")
    end

    constraints = processed.refiners
    bounds = _get_bounds(constraints, points, false)

    search_points = if isnothing(bounds.max)
        error("Cannot determine search domain size")
    else
        bounds.max
    end

    ret = _group_solve(search_points, constraints)
    return ret.group
end
Group = group

"""
    coset(args...; points=nothing) -> GAP.GapObj or nothing

Find the coset of permutations satisfying the given constraints,
or `nothing` if the coset is empty.

Ported from `VoleFind.Coset` in GAP.
"""
function coset(args...; points::Union{Int,Nothing}=nothing)
    if isempty(args)
        error("VoleFind.coset: At least one argument must be given")
    end

    arglist = collect(args)
    if !isnothing(points)
        push!(arglist, points)
    end

    processed = _process_constraints(arglist)
    if processed.is_known_empty
        return nothing
    end

    constraints = processed.refiners
    bounds = _get_bounds(constraints, points, false)

    search_points = if isnothing(bounds.max)
        error("Cannot determine search domain size")
    else
        bounds.max
    end

    ret = _coset_solve(search_points, constraints)

    if !isnothing(ret.cosetrep)
        return GAP.Globals.RightCoset(ret.group, ret.cosetrep)
    else
        return nothing
    end
end
Coset = coset

"""
    canonical(G, args...; points=nothing) -> NamedTuple{(:group, :canonical)}

Find the canonical form of the search problem defined by the constraints,
working within the group `G`.

Returns a named tuple with:
- `group`: the automorphism group of the canonical form
- `canonical`: the canonical permutation

Ported from `VoleFind.Canonical` in GAP.
"""
function canonical(G, args...; points::Union{Int,Nothing}=nothing)
    if !isa(G, GAP.GapObj) || !GAP.Globals.IsPermGroup(G)
        error("VoleFind.canonical: The first argument must be a perm group")
    end
    if isempty(args)
        error("VoleFind.canonical: At least two arguments must be given")
    end

    constraints_raw = collect(args)

    # Check for invalid constraint types (perm groups as additional args)
    for c in constraints_raw
        if c isa GAP.GapObj && GAP.Globals.IsPermGroup(c)
            error("VoleFind.canonical: A perm group is not valid as an additional argument; " *
                  "to canonise a group under conjugation, use Constraint.normalize(H)")
        end
    end

    processed = _process_constraints(constraints_raw)
    constraints = processed.refiners

    bounds = _get_bounds(vcat(constraints, [G]), points, false)
    search_points = isnothing(bounds.max) ? error("Cannot determine search domain") : bounds.max

    ret = _canonical_solve(search_points, G, constraints)
    return (group=ret.group, canonical=ret.canonical)
end
Canonical = canonical

"""
    canonical_perm(G, args...; points=nothing) -> GAP.GapObj

Convenience: return just the canonical permutation from `canonical`.

Ported from `VoleFind.CanonicalPerm` in GAP.
"""
function canonical_perm(G, args...; points::Union{Int,Nothing}=nothing)
    r = canonical(G, args...; points=points)
    return r.canonical
end
CanonicalPerm = canonical_perm

end # module VoleFind
