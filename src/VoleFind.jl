# Vole.jl: Native interface (VoleFind functions)
# Ported from gap/interface.gi

"""
    VoleFind

The native Vole interface for finding permutations satisfying constraints.

## Example
```julia
using Vole

G = GAP.Globals.SymmetricGroup(5)
S = [2, 3, 4]

# Find the stabilizer of S in G
VoleFind.group(G, Constraint.stabilize(S, :on_sets))

# Find a permutation mapping [1,2] to [3,4]
VoleFind.representative(Constraint.transport([1,2], [3,4], :on_sets))
```
"""
module VoleFind

using GAP
using ..: _process_constraints, _get_bounds, _coset_single_solve, _group_solve,
          _coset_solve, _canonical_solve, Constraint, _AnyRefiner,
          _VoleRefiner, _GapGroupRefiner

# Helper: create a bounds-only refiner from a GAP group's LargestMovedPoint
function _bounds_refiner(G::GAP.GapObj)
    lmp = Int(GAP.Globals.LargestMovedPoint(G))
    _VoleRefiner(Dict{String,Any}(), lmp, lmp, true)
end

# -------------------------------------------------------------------------
# VoleFind.representative
# Ported from VoleFind.Representative in gap/interface.gi
# -------------------------------------------------------------------------

"""
    representative(args...; points=nothing) -> GAP.GapObj or nothing

Find a permutation satisfying all given constraints, or `nothing` if none exists.
"""
function representative(args...; points::Union{Int,Nothing}=nothing)
    isempty(args) && error("VoleFind.representative: at least one argument required")

    arglist = Any[args...]
    isnothing(points) || push!(arglist, points)

    proc = _process_constraints(arglist)
    proc.is_known_empty && return nothing

    bounds = _get_bounds(proc.refiners, points, true)
    n = isnothing(bounds.max) ? max(2, bounds.min) : min(bounds.min, bounds.max)

    ret = _coset_single_solve(n, proc.refiners)
    return ret.sol  # nothing or a GAP permutation
end
rep = representative
Representative = representative
Rep = representative

# -------------------------------------------------------------------------
# VoleFind.group
# Ported from VoleFind.Group in gap/interface.gi
# -------------------------------------------------------------------------

"""
    group(args...; points=nothing) -> GAP.GapObj

Find the group of permutations satisfying all given (group) constraints.
"""
function group(args...; points::Union{Int,Nothing}=nothing)
    isempty(args) && error("VoleFind.group: at least one argument required")

    arglist = Any[args...]
    isnothing(points) || push!(arglist, points)

    proc = _process_constraints(arglist)
    proc.is_group || error("VoleFind.group: constraints are not all group constraints")

    bounds = _get_bounds(proc.refiners, points, false)
    n = bounds.max  # _get_bounds errors if this is nothing (allow_max_inf=false)

    ret = _group_solve(n, proc.refiners)
    return ret.group
end
Group = group

# -------------------------------------------------------------------------
# VoleFind.coset
# Ported from VoleFind.Coset in gap/interface.gi
# -------------------------------------------------------------------------

"""
    coset(args...; points=nothing) -> GAP.GapObj or nothing

Find a right coset of permutations satisfying all given constraints,
or `nothing` if the coset is empty.
"""
function coset(args...; points::Union{Int,Nothing}=nothing)
    isempty(args) && error("VoleFind.coset: at least one argument required")

    arglist = Any[args...]
    isnothing(points) || push!(arglist, points)

    proc = _process_constraints(arglist)
    proc.is_known_empty && return nothing

    bounds = _get_bounds(proc.refiners, points, false)
    n = bounds.max

    ret = _coset_solve(n, proc.refiners)
    if !isnothing(ret.cosetrep)
        return GAP.Globals.RightCoset(ret.group, ret.cosetrep)
    else
        return nothing
    end
end
Coset = coset

# -------------------------------------------------------------------------
# VoleFind.canonical
# Ported from VoleFind.Canonical in gap/interface.gi
# -------------------------------------------------------------------------

"""
    canonical(G, args...; points=nothing) -> NamedTuple{(:group, :canonical)}

Find the canonical permutation and automorphism group for the problem
defined by `args`, working within the group `G`.

Returns `(group=AutGroup, canonical=CanonicalPerm)`.
"""
function canonical(G, args...; points::Union{Int,Nothing}=nothing)
    if !(G isa GAP.GapObj && Bool(GAP.Globals.IsPermGroup(G)))
        error("VoleFind.canonical: The first argument must be a perm group")
    end
    isempty(args) && error("VoleFind.canonical: at least two arguments required")

    for a in args
        if a isa GAP.GapObj && Bool(GAP.Globals.IsPermGroup(a))
            error("VoleFind.canonical: a perm group is not valid as an additional argument; " *
                  "to canonise a group under conjugation, use Constraint.normalize(H)")
        end
    end

    proc = _process_constraints(collect(args))
    constraints = proc.refiners

    # Add G's LMP as a bound
    g_bounds_refiner = _bounds_refiner(G)
    bounds = _get_bounds(vcat(constraints, [g_bounds_refiner]), points, false)
    n = bounds.max

    ret = _canonical_solve(n, G, constraints)
    return (group=ret.group, canonical=ret.canonical)
end
Canonical = canonical

"""
    canonical_perm(G, args...; points=nothing) -> GAP.GapObj

Return just the canonical permutation from `canonical`.
"""
function canonical_perm(G, args...; points::Union{Int,Nothing}=nothing)
    canonical(G, args...; points=points).canonical
end
CanonicalPerm = canonical_perm

end # module VoleFind
