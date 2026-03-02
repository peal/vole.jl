# Constraint.jl — Julia constraint constructors for Vole.
# Each function returns a Julia AbstractConstraint struct (not a GAP object).
#
# Actions are specified using the singleton constants:
#   on_points, on_sets, on_tuples, on_sets_sets, on_sets_tuples, on_digraphs

"""
    Constraint

Julia constructors for Vole constraint objects.
"""
module Constraint

using ..Vole: StabilizeConstraint, TransportConstraint,
              InGroupConstraint, InCosetConstraint,
              NormalizeConstraint, CentralizeConstraint,
              MovedPointsConstraint, LargestMovedPointConstraint,
              IsEvenConstraint, IsOddConstraint, NoneConstraint,
              BTKitInCosetRefiner, GBConInCosetRefiner,
              RefinerConstraint,
              AbstractAction, OnPoints,
              on_points

"""
    stabilize(obj, action=on_points) → AbstractConstraint

Constraint that `obj^g = obj` under `action`.
"""
stabilize(obj, action::AbstractAction = on_points) = StabilizeConstraint(obj, action)

"""
    transport(source, target, action=on_points) → AbstractConstraint

Constraint that `source^g = target` under `action`.
"""
transport(source, target, action::AbstractAction = on_points) =
    TransportConstraint(source, target, action)

"""
    in_group(G) → AbstractConstraint

Constraint that `g ∈ G` (a permutation group).
Uses the GBCon (orbital graph) strategy for strongest refinement.
Use `in_group_btkit` for the simpler orbit-only strategy.
"""
in_group(G) = RefinerConstraint(GBConInCosetRefiner(G))

"""
    in_coset(C) → AbstractConstraint

Constraint that `g ∈ C` (a right coset).
"""
in_coset(C) = InCosetConstraint(C)

"""
    normalize(H) → AbstractConstraint

Constraint that `g` normalizes the group `H`.
"""
normalize(H) = NormalizeConstraint(H)

"""
    centralize(x) → AbstractConstraint

Constraint that `g` centralizes `x` (a permutation or group).
"""
centralize(x) = CentralizeConstraint(x)

"""
    moved_points(pts) → AbstractConstraint

Constraint that `g` only moves points in `pts`.
"""
function moved_points(pts)
    v = pts isa AbstractVector ? collect(Int, pts) :
        Vector{Int}(GAP.gap_to_julia(pts))
    MovedPointsConstraint(v)
end

"""
    largest_moved_point(k) → AbstractConstraint

Constraint that `g` moves no point greater than `k`.
"""
largest_moved_point(k::Integer) = LargestMovedPointConstraint(Int(k))

"""
    is_even() → AbstractConstraint

Constraint that `g` is an even permutation.
"""
is_even() = IsEvenConstraint()

"""
    is_odd() → AbstractConstraint

Constraint that `g` is an odd permutation.
"""
is_odd() = IsOddConstraint()

"""
    none() → AbstractConstraint

Constraint with no solutions (always fails).
"""
none() = NoneConstraint()

# ─── StabTree-based refiners ──────────────────────────────────────────────────

"""
    in_group_btkit(G) → AbstractConstraint

StabTree-based in-group constraint using orbit partitioning only.
Port of `BTKit_Refiner.InGroupSimple` from BacktrackKit.
"""
in_group_btkit(G) = RefinerConstraint(BTKitInCosetRefiner(G))

"""
    in_coset_btkit(G, perm) → AbstractConstraint

StabTree-based in-coset constraint using orbit partitioning only.
Port of `BTKit_Refiner.InCosetSimple` from BacktrackKit.
"""
in_coset_btkit(G, perm) = RefinerConstraint(BTKitInCosetRefiner(G, perm))

"""
    in_group_gbcon(G) → AbstractConstraint

StabTree-based in-group constraint using orbit partitioning and orbital graphs.
Port of `GB_Con.InGroupSimple` from GraphBacktracking.
"""
in_group_gbcon(G) = RefinerConstraint(GBConInCosetRefiner(G))

"""
    in_coset_gbcon(G, perm) → AbstractConstraint

StabTree-based in-coset constraint using orbit partitioning and orbital graphs.
Port of `GB_Con.InCosetSimple` from GraphBacktracking.
"""
in_coset_gbcon(G, perm) = RefinerConstraint(GBConInCosetRefiner(G, perm))

end # module Constraint
