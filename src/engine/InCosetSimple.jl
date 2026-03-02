# InCosetSimple.jl — Refiners using StabTree for group/coset constraints.
#
# Ports two variants from the GAP Vole/BacktrackKit dependency:
#
#   BTKitInCosetRefiner   — orbits only.
#     Port of BTKit_Refiner.InCosetSimple
#     (BacktrackKit/gap/refiners/canonicalrefiners.g)
#     Simpler and faster; suitable when orbital-graph information is not needed.
#
#   GBConInCosetRefiner   — orbits + reduced orbital graphs.
#     Port of GB_Con.InCosetSimple
#     (GraphBacktracking/gap/constraints/canonicalconstraints.g)
#     More powerful: orbital graphs give extra partition refinement at the cost
#     of computing (and caching) them via StabTree.
#
# Both refiners:
#   - accept a GAP group G and an optional GAP coset representative perm
#     (omit perm, or pass identity, for the group-search case)
#   - use side == Right to detect "actual search" vs side == Left for rbase
#     (mirrors GAP's buildingRBase flag: Left = building, Right = searching)
#   - cache stabilizer-tree results via StabTree(G)

# ─── Shared refinement helper ────────────────────────────────────────────────

"""
    _incoset_refine!(r, ds, side, with_graphs) → Bool

Core refinement step shared by both refiner variants.

When `side == Right` (actual search phase), applies `r.invperm` to the current
fixed-point tuple before querying the StabTree — exactly mirroring the GAP
`buildingRBase = false` branch where `p := invperm`.

When `side == Left` (rbase-building phase), uses the identity — mirroring
`buildingRBase = true` where `p := ()`.

Partition cells are refined by the orbit label of each point's `p`-image.
If `with_graphs`, the reduced orbital graphs of the stabilizer are also added
to the digraph stack (transformed back to original coordinates via `p^-1 = perm`).
"""
function _incoset_refine!(r, ds::DomainState, side::Side, with_graphs::Bool)
    n = base_domain_size(ds.partition)
    p = (side == Right) ? r.invperm : GAP.Globals.One(r.group)

    fixed   = ds.partition.base_fixed_values
    fixed_p = Int[Int(GAP.gap_to_julia(GAP.Globals.OnPoints(pt, p))) for pt in fixed]

    # Orbit labels in the p-transformed domain
    orbs = stab_tree_stabilizer_orbits(r.group, fixed_p, n)
    labels = zeros(Int, n)
    for (i, o) in enumerate(orbs)
        for pt in o
            1 <= pt <= n && (labels[pt] = i)
        end
    end

    # Refine: color x by the orbit of x^p
    ds_refine_base_by!(ds, x -> begin
        img = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(x, p)))
        1 <= img <= n ? labels[img] : 0
    end) || return false

    if with_graphs
        # Orbital graphs are in the p-domain; transform to original via p^-1
        graphs = stab_tree_reduced_orbital_graphs(r.group, fixed_p, n)
        orig_perm = (side == Right) ? r.perm : GAP.Globals.One(r.group)
        for dg in graphs
            ds_add_graph!(ds, digraph_apply_perm(dg, orig_perm))
        end
    end

    true
end

# ─── BTKitInCosetRefiner ─────────────────────────────────────────────────────

"""
    BTKitInCosetRefiner

Refiner for in-group / in-coset constraints using StabTree orbit partitioning.
Uses orbit coloring only (no orbital graphs).

Port of `BTKit_Refiner.InCosetSimple` from BacktrackKit.
"""
mutable struct BTKitInCosetRefiner <: AbstractRefiner
    group::Any      # GAP permutation group
    perm::Any       # coset representative (identity for group case)
    invperm::Any    # perm^-1
    depth::Int
end

BTKitInCosetRefiner(group) =
    BTKitInCosetRefiner(group, GAP.Globals.One(group), GAP.Globals.One(group), 0)
BTKitInCosetRefiner(group, perm) =
    BTKitInCosetRefiner(group, perm, GAP.Globals.Inverse(perm), 0)

name(::BTKitInCosetRefiner)      = "BTKitInCoset"
is_group(r::BTKitInCosetRefiner) = Bool(GAP.Globals.IsOne(r.perm))

function check(r::BTKitInCosetRefiner, perm)
    if is_group(r)
        Bool(perm in r.group)
    else
        Bool(perm in GAP.Globals.RightCoset(r.group, r.perm))
    end
end

any_image(::BTKitInCosetRefiner, perm, ::Side) = nothing
any_compare(::BTKitInCosetRefiner, l, r2)      = 0

refine_begin!(r::BTKitInCosetRefiner, ds::DomainState, side::Side) =
    _incoset_refine!(r, ds, side, false)
refine_fixed_points!(r::BTKitInCosetRefiner, ds::DomainState, side::Side) =
    _incoset_refine!(r, ds, side, false)

refiner_save_state!(r::BTKitInCosetRefiner)    = (r.depth += 1)
refiner_restore_state!(r::BTKitInCosetRefiner) = (r.depth -= 1)
refiner_state_depth(r::BTKitInCosetRefiner)    = r.depth

function refiner_max_point(r::BTKitInCosetRefiner)
    lmp_g = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(r.group)))
    lmp_p = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(r.perm)))
    max(lmp_g, lmp_p, 2)
end

# ─── GBConInCosetRefiner ─────────────────────────────────────────────────────

"""
    GBConInCosetRefiner

Refiner for in-group / in-coset constraints using StabTree orbit partitioning
plus reduced orbital graphs added to the digraph stack.

Port of `GB_Con.InCosetSimple` from GraphBacktracking.
More powerful than `BTKitInCosetRefiner` at the cost of computing orbital graphs.
"""
mutable struct GBConInCosetRefiner <: AbstractRefiner
    group::Any
    perm::Any
    invperm::Any
    depth::Int
end

GBConInCosetRefiner(group) =
    GBConInCosetRefiner(group, GAP.Globals.One(group), GAP.Globals.One(group), 0)
GBConInCosetRefiner(group, perm) =
    GBConInCosetRefiner(group, perm, GAP.Globals.Inverse(perm), 0)

name(::GBConInCosetRefiner)      = "GBConInCoset"
is_group(r::GBConInCosetRefiner) = Bool(GAP.Globals.IsOne(r.perm))

function check(r::GBConInCosetRefiner, perm)
    if is_group(r)
        Bool(perm in r.group)
    else
        Bool(perm in GAP.Globals.RightCoset(r.group, r.perm))
    end
end

any_image(::GBConInCosetRefiner, perm, ::Side) = nothing
any_compare(::GBConInCosetRefiner, l, r2)      = 0

refine_begin!(r::GBConInCosetRefiner, ds::DomainState, side::Side) =
    _incoset_refine!(r, ds, side, true)
refine_fixed_points!(r::GBConInCosetRefiner, ds::DomainState, side::Side) =
    _incoset_refine!(r, ds, side, true)

refiner_save_state!(r::GBConInCosetRefiner)    = (r.depth += 1)
refiner_restore_state!(r::GBConInCosetRefiner) = (r.depth -= 1)
refiner_state_depth(r::GBConInCosetRefiner)    = r.depth

function refiner_max_point(r::GBConInCosetRefiner)
    lmp_g = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(r.group)))
    lmp_p = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(r.perm)))
    max(lmp_g, lmp_p, 2)
end
