"""
    Vole

A Julia implementation of the Vole backtrack search engine for permutation groups.
Uses GAP.jl for group construction at the end of search.

## Submodules
- `Constraint`  — Create constraint objects
- `VoleRefiner` — Create low-level refiner objects
- `VoleFind`    — Core search interface (group/coset/representative/canonical)

## Wrapper functions
`stabilizer`, `normalizer`, `centralizer`, `is_conjugate`, `representative_action`,
`two_closure`, `canonical_perm`, `canonical_image`, `automorphism_group`,
`canonical_digraph`, `digraph_canonical_labelling`, `isomorphism_digraphs`,
`is_isomorphic_digraph`, `intersect`.
"""
module Vole

using GAP

# ─── Action symbol → GAP function ─────────────────────────────────────────────

"""Convert a Julia action symbol to the corresponding GAP action function."""
function _action_to_gap(action::Symbol)
    if action == :on_points
        GAP.Globals.OnPoints
    elseif action == :on_sets
        GAP.Globals.OnSets
    elseif action == :on_tuples
        GAP.Globals.OnTuples
    elseif action == :on_sets_sets
        GAP.Globals.OnSetsSets
    elseif action == :on_sets_tuples
        GAP.Globals.OnSetsTuples
    elseif action == :on_digraphs
        GAP.Globals.OnDigraphs
    else
        error("Vole: unknown action :$action")
    end
end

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

# ─── Exports ──────────────────────────────────────────────────────────────────

export VoleFind, Constraint, VoleRefiner

# Note: 'intersect' is NOT exported to avoid conflict with Base.intersect.
# Use Vole.Intersect (uppercase) or import Vole: intersect explicitly.
export Intersect
export stabilizer, stabiliser, Stabilizer, Stabiliser
export normalizer, normaliser, Normalizer, Normaliser
export centralizer, centraliser, Centralizer, Centraliser
export is_conjugate, IsConjugate
export representative_action, RepresentativeAction
export two_closure, TwoClosure
export canonical_perm, CanonicalPerm, canonical_image_perm, CanonicalImagePerm
export canonical_image, CanonicalImage
export automorphism_group, AutomorphismGroup
export canonical_digraph, CanonicalDigraph
export digraph_canonical_labelling, DigraphCanonicalLabelling
export isomorphism_digraphs, IsomorphismDigraphs
export is_isomorphic_digraph, IsIsomorphicDigraph

end # module Vole
