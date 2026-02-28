# Vole.jl: Constraint type definitions and constructors
# Ported from gap/constraints.gd

"""
    Constraint

Namespace for Vole constraint constructors, mirroring the GAP `Constraint` record.

## Examples
```julia
using Vole
Constraint.stabilize([1,2,3], :on_sets)
Constraint.transport([1,2], [3,4], :on_sets)
Constraint.in_group(G)
Constraint.normalize(H)
Constraint.moved_points([1,2,3,4])
Constraint.largest_moved_point(4)
```
"""
module Constraint

# A Vole constraint is a tagged union of possible search constraints.
# These are converted to _VoleRefiner objects by VoleRefiner.from_constraint.
struct VoleConstraint
    kind::Symbol     # :stabilize, :transport, :in_group, :in_coset, :normalize,
                     # :centralize, :moved_points, :largest_moved_point,
                     # :is_even, :is_odd, :none
    source::Any      # primary object (group G, set, digraph, etc.)
    result::Any      # secondary object for transporter constraints
    action::Symbol   # :on_points, :on_sets, :on_tuples, :on_sets_sets,
                     # :on_sets_tuples, :on_digraphs, :on_tuples_digraphs,
                     # :on_tuples_tuples, :on_tuples_sets
    is_group::Bool   # true if this constraint defines a group (not coset)
    is_empty::Bool   # true if provably no permutation satisfies this
end

"""
    stabilize(obj, action=:on_points) -> VoleConstraint

Constraint that permutations stabilize `obj` under `action`.
"""
stabilize(obj, action::Symbol=:on_points) =
    VoleConstraint(:stabilize, obj, nothing, action, true, false)
stabilise = stabilize
Stabilize = stabilize
Stabilise = stabilize

"""
    transport(source, result, action=:on_points) -> VoleConstraint

Constraint that permutations map `source` to `result` under `action`.
"""
transport(source, result, action::Symbol=:on_points) =
    VoleConstraint(:transport, source, result, action, false, false)
Transport = transport

"""
    in_group(G) -> VoleConstraint

Constraint that permutations lie in the group `G`.
"""
in_group(G) = VoleConstraint(:in_group, G, nothing, :on_points, true, false)
InGroup = in_group

"""
    in_coset(C) -> VoleConstraint

Constraint that permutations lie in the right coset `C`.
"""
in_coset(C) = VoleConstraint(:in_coset, C, nothing, :on_points, false, false)
InCoset = in_coset

"""
    normalize(H) -> VoleConstraint

Constraint that permutations normalize the group `H`.
"""
normalize(H) = VoleConstraint(:normalize, H, nothing, :on_points, true, false)
normalise = normalize
Normalize = normalize
Normalise = normalize

"""
    centralize(x) -> VoleConstraint

Constraint that permutations centralize `x` (a permutation or group).
"""
centralize(x) = VoleConstraint(:centralize, x, nothing, :on_points, true, false)
centralise = centralize
Centralize = centralize
Centralise = centralize

"""
    moved_points(pts::AbstractVector{Int}) -> VoleConstraint

Constraint that permutations move only points in `pts` (i.e., in `Sym(pts)`).
"""
moved_points(pts::AbstractVector{<:Integer}) =
    VoleConstraint(:moved_points, Vector{Int}(pts), nothing, :on_points, true, false)
MovedPoints = moved_points

"""
    largest_moved_point(k::Int) -> VoleConstraint

Constraint that permutations move no point larger than `k`.
"""
largest_moved_point(k::Integer) =
    VoleConstraint(:largest_moved_point, Int(k), nothing, :on_points, true, false)
LargestMovedPoint = largest_moved_point

"""
    is_even() -> VoleConstraint

Constraint that permutations are even (lie in the alternating group).
"""
is_even() = VoleConstraint(:is_even, nothing, nothing, :on_points, true, false)
IsEven = is_even

"""
    is_odd() -> VoleConstraint

Constraint that permutations are odd (sign = -1).
"""
is_odd() = VoleConstraint(:is_odd, nothing, nothing, :on_points, false, false)
IsOdd = is_odd

"""
    none() -> VoleConstraint

The empty constraint (no permutation satisfies it).
"""
none() = VoleConstraint(:none, nothing, nothing, :on_points, true, true)
None = none

end # module Constraint
