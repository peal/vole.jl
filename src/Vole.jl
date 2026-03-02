"""
    Vole

A Julia implementation of the Vole backtrack search engine for permutation groups.
Uses GAP.jl for group construction at the end of search.

## Actions
`on_points`, `on_sets`, `on_tuples`, `on_sets_sets`, `on_sets_tuples`, `on_digraphs`,
`on_permuted`

## Search functions
`find_group`, `find_representative`, `find_coset`

## Constraint constructors (also in the `Constraint` submodule)
`stabilize`, `transport`, `in_group`, `in_coset`, `normalize`, `centralize`,
`moved_points`, `largest_moved_point`, `is_even`, `is_odd`, `none`

## Wrapper functions
`stabilizer`, `normalizer`, `centralizer`, `is_conjugate`, `representative_action`,
`two_closure`, `canonical_perm`, `canonical_image`, `canonical_form`,
`automorphism_group`, `canonical_digraph`, `digraph_canonical_labelling`,
`isomorphism_digraphs`, `is_isomorphic_digraph`, `intersect`.

## Submodules
- `Constraint`  — Create constraint objects
- `VoleRefiner` — Create low-level refiner objects
- `VoleFind`    — Core search interface (group/coset/representative/canonical)
"""
module Vole

using GAP

# ─── Action types ─────────────────────────────────────────────────────────────

"""
Abstract type for Vole actions. Use the singleton constants:
`on_points`, `on_sets`, `on_tuples`, `on_sets_sets`, `on_sets_tuples`, `on_digraphs`,
`on_permuted`.
"""
abstract type AbstractAction end

struct OnPoints     <: AbstractAction end
struct OnSets       <: AbstractAction end
struct OnTuples     <: AbstractAction end
struct OnSetsSets   <: AbstractAction end
struct OnSetsTuples <: AbstractAction end
struct OnDigraphs   <: AbstractAction end
struct OnPermuted   <: AbstractAction end

"""Action singleton: apply permutations to individual points."""
const on_points      = OnPoints()
"""Action singleton: apply permutations to sets of points."""
const on_sets        = OnSets()
"""Action singleton: apply permutations to tuples (ordered lists) of points."""
const on_tuples      = OnTuples()
"""Action singleton: apply permutations to sets of sets."""
const on_sets_sets   = OnSetsSets()
"""Action singleton: apply permutations to sets of tuples."""
const on_sets_tuples = OnSetsTuples()
"""Action singleton: apply permutations to digraphs (vertex relabelling)."""
const on_digraphs    = OnDigraphs()
"""
Action singleton: `Permuted(list, perm)`, where `new[i^perm] = list[i]`.

Implemented internally as a tuple of set stabilizers/transporters, one per distinct value
(indexed in sorted order). The permutation acts on the indices `1..length(list)`.
"""
const on_permuted    = OnPermuted()

"""Convert a Vole action to the corresponding GAP action function."""
_action_to_gap(::OnPoints)     = GAP.Globals.OnPoints
_action_to_gap(::OnSets)       = GAP.Globals.OnSets
_action_to_gap(::OnTuples)     = GAP.Globals.OnTuples
_action_to_gap(::OnSetsSets)   = GAP.Globals.OnSetsSets
_action_to_gap(::OnSetsTuples) = GAP.Globals.OnSetsTuples
_action_to_gap(::OnDigraphs)   = GAP.Globals.OnDigraphs
_action_to_gap(::OnPermuted)   = GAP.Globals.Permuted

# ─── Engine: include order matters (types before methods) ─────────────────────

include("engine/Trace.jl")      # TraceEvent, Tracer
include("engine/Partition.jl")  # PartitionStack (uses Tracer)
include("engine/Digraph.jl")    # Digraph, DigraphStack
include("engine/Refiners.jl")   # AbstractRefiner, DomainState, all refiners
include("engine/Solutions.jl")   # UnionFind, Solutions
include("engine/Search.jl")      # SearchState, backtrack search
include("engine/StabTree.jl")    # STNode, StabTree, orbital graphs
include("engine/InCosetSimple.jl") # BTKitInCosetRefiner, GBConInCosetRefiner
include("engine/Solve.jl")       # Constraint types, top-level solve

# ─── API modules ──────────────────────────────────────────────────────────────

include("Constraint.jl")
include("VoleRefiner.jl")
include("VoleFind.jl")
include("Wrapper.jl")

# ─── Flat re-exports from Constraint ──────────────────────────────────────────
# Allow using stabilize(...) directly without the Constraint. prefix.

import .Constraint: stabilize, transport, in_group, in_coset, normalize, centralize,
                    moved_points, largest_moved_point, is_even, is_odd, none,
                    in_group_btkit, in_coset_btkit, in_group_gbcon, in_coset_gbcon

# ─── Top-level search aliases (proposal C) ────────────────────────────────────

"""
    find_group(args...; points=0) → GAP permutation group

Find the group of permutations satisfying all given constraints.
Alias for `VoleFind.group`.
"""
const find_group = VoleFind.group

"""
    find_representative(args...; points=0) → GAP permutation or nothing

Find a permutation satisfying all given constraints, or `nothing`.
Alias for `VoleFind.representative`.
"""
const find_representative = VoleFind.representative

"""
    find_coset(args...; points=0) → GAP right coset or nothing

Find the right coset of permutations satisfying all given constraints.
Alias for `VoleFind.coset`.
"""
const find_coset = VoleFind.coset

# ─── Base.intersect extension (proposal B) ────────────────────────────────────

import Base: intersect

"""
    intersect(permcolls...) → GAP group or coset

Find the intersection of perm groups and/or right cosets.
Extends `Base.intersect` for GAP permutation groups and cosets.
"""
function intersect(permcolls::GAP.GapObj...)
    isempty(permcolls) &&
        error("Vole.intersect: at least one perm group or right coset must be given")
    constraints = [VoleFind._normalise_arg(c) for c in permcolls]
    vole_group(constraints...)
end

# Also allow a single vector argument
function intersect(permcolls::AbstractVector)
    isempty(permcolls) &&
        error("Vole.intersect: at least one perm group or right coset must be given")
    for c in permcolls
        isnothing(c) && error("Vole.intersect: arguments must not be nothing")
    end
    constraints = [VoleFind._normalise_arg(c) for c in permcolls]
    vole_group(constraints...)
end

# ─── Exports ──────────────────────────────────────────────────────────────────

# Submodules
export VoleFind, Constraint, VoleRefiner

# Action types and singletons
export AbstractAction, OnPoints, OnSets, OnTuples, OnSetsSets, OnSetsTuples, OnDigraphs, OnPermuted
export on_points, on_sets, on_tuples, on_sets_sets, on_sets_tuples, on_digraphs, on_permuted

# Top-level search functions
export find_group, find_representative, find_coset

# Constraint constructors (flattened from Constraint module)
export stabilize, transport, in_group, in_coset, normalize, centralize
export moved_points, largest_moved_point, is_even, is_odd, none
export in_group_btkit, in_coset_btkit, in_group_gbcon, in_coset_gbcon

# Wrapper functions
export intersect
export stabilizer, normalizer, centralizer
export is_conjugate, representative_action
export two_closure
export canonical_perm, canonical_image, canonical_form, CanonicalForm
export automorphism_group
export canonical_digraph, digraph_canonical_labelling
export isomorphism_digraphs, is_isomorphic_digraph

end # module Vole
