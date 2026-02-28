# Vole.jl: Constraint types
# Ported from gap/constraints.gd and gap/refiners.gi (VoleRefiner.FromConstraint)

"""
    _VoleConstraint

Internal representation of a Vole constraint (before conversion to refiner).
"""
struct _VoleConstraint
    # The kind: :stabilize, :transport, :in_group, :in_coset, :normalize,
    #           :centralize, :moved_points, :largest_moved_point, :is_even, :is_odd, :none
    kind::Symbol
    # Primary object (source for transporters, object for stabilizers)
    source::Any
    # Secondary object (result for transporters)
    result::Any
    # Action symbol: :on_sets, :on_tuples, :on_sets_sets, :on_sets_tuples,
    #               :on_digraphs, :on_tuples_digraphs, :on_points
    action::Symbol
    # Whether this is a group constraint (vs coset)
    is_group::Bool
    # Whether this constraint is provably empty (no solutions)
    is_empty::Bool
end

"""
    Constraint

Namespace for Vole constraint constructors, mirroring the GAP `Constraint` record.

## Examples
```julia
Constraint.stabilize([1,2,3], :on_sets)
Constraint.transport([1,2], [3,4], :on_sets)
Constraint.in_group(G)
Constraint.in_coset(C)
Constraint.normalize(H)
Constraint.centralize(g)
Constraint.moved_points([1,2,3,4])
Constraint.largest_moved_point(4)
Constraint.is_even()
Constraint.is_odd()
Constraint.none()
```
"""
module Constraint

using ..Vole: _VoleConstraint

"""
    stabilize(obj, action=:on_points) -> _VoleConstraint

Constraint that permutations stabilize `obj` under `action`.
"""
function stabilize(obj, action::Symbol=:on_points)
    _VoleConstraint(:stabilize, obj, nothing, action, true, false)
end
# Alias
stabilise = stabilize

"""
    transport(source, result, action=:on_points) -> _VoleConstraint

Constraint that permutations map `source` to `result` under `action`.
"""
function transport(source, result, action::Symbol=:on_points)
    if source == result
        return stabilize(source, action)
    end
    _VoleConstraint(:transport, source, result, action, false, false)
end

"""
    in_group(G) -> _VoleConstraint

Constraint that permutations lie in the group `G`.
"""
function in_group(G)
    _VoleConstraint(:in_group, G, nothing, :on_points, true, false)
end
InGroup = in_group

"""
    in_coset(C) -> _VoleConstraint

Constraint that permutations lie in the right coset `C`.
"""
function in_coset(C)
    _VoleConstraint(:in_coset, C, nothing, :on_points, false, false)
end
InCoset = in_coset

"""
    normalize(H) -> _VoleConstraint

Constraint that permutations normalize the group `H`.
(Stabilizer of `H` under conjugation.)
"""
function normalize(H)
    _VoleConstraint(:normalize, H, nothing, :on_points, true, false)
end
normalise = normalize

"""
    centralize(x) -> _VoleConstraint

Constraint that permutations centralize `x` (a permutation or group).
"""
function centralize(x)
    _VoleConstraint(:centralize, x, nothing, :on_points, true, false)
end
centralise = centralize

"""
    moved_points(pts) -> _VoleConstraint

Constraint that permutations move only points in `pts`.
(Equivalent to being in `Sym(pts)`.)
"""
function moved_points(pts::AbstractVector{Int})
    _VoleConstraint(:moved_points, pts, nothing, :on_points, true, false)
end
MovedPoints = moved_points

"""
    largest_moved_point(k::Int) -> _VoleConstraint

Constraint that permutations move no point larger than `k`.
"""
function largest_moved_point(k::Int)
    _VoleConstraint(:largest_moved_point, k, nothing, :on_points, true, false)
end
LargestMovedPoint = largest_moved_point

"""
    is_even() -> _VoleConstraint

Constraint that permutations are even (in the alternating group).
"""
function is_even()
    _VoleConstraint(:is_even, nothing, nothing, :on_points, true, false)
end
IsEven = is_even

"""
    is_odd() -> _VoleConstraint

Constraint that permutations are odd.
"""
function is_odd()
    _VoleConstraint(:is_odd, nothing, nothing, :on_points, false, false)
end
IsOdd = is_odd

"""
    none() -> _VoleConstraint

The empty constraint (no permutation satisfies it).
"""
function none()
    _VoleConstraint(:none, nothing, nothing, :on_points, true, true)
end
None = none

end # module Constraint
