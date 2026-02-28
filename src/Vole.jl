# Vole.jl: Backtrack search in permutation groups with graphs
# A Julia package by Mun See Chang, Christopher Jefferson, and Wilf A. Wilson.
#
# SPDX-License-Identifier: MPL-2.0
#
# Based on the Vole GAP package: https://github.com/peal/vole

module Vole

using GAP
using JSON3

# -------------------------------------------------------------------------
# Core internal types (defined here so submodules can import them)
# -------------------------------------------------------------------------

"""
    _VoleRefiner

Internal representation of a Vole refiner: a constraint pre-processed into
the JSON format the Rust engine expects, with metadata for bounds computation.
"""
struct _VoleRefiner
    con::Dict{String,Any}           # JSON-serialisable constraint for Rust
    largest_required_point::Int     # min n s.t. search in Sym([1..n]) suffices
    largest_moved_point::Union{Int,Nothing}  # upper bound on n (nothing = ∞)
    is_group_constraint::Bool       # true iff represents a group (not coset)
end

"""
    _GapGroupRefiner

A refiner backed by a GAP group that requires GAP callbacks from the Rust engine.
Used for groups that cannot be handled purely by the Rust engine (non-symmetric).
"""
struct _GapGroupRefiner
    gap_obj::Any         # The GAP group/permutation object
    con::Dict{String,Any}
    largest_required_point::Int
    largest_moved_point::Union{Int,Nothing}
    is_group_constraint::Bool
end

# Treat _GapGroupRefiner like a _VoleRefiner for dispatch purposes
_refiner_con(r::_VoleRefiner) = r.con
_refiner_con(r::_GapGroupRefiner) = r.con
_refiner_lrp(r::_VoleRefiner) = r.largest_required_point
_refiner_lrp(r::_GapGroupRefiner) = r.largest_required_point
_refiner_lmp(r::_VoleRefiner) = r.largest_moved_point
_refiner_lmp(r::_GapGroupRefiner) = r.largest_moved_point
_refiner_is_group(r::_VoleRefiner) = r.is_group_constraint
_refiner_is_group(r::_GapGroupRefiner) = r.is_group_constraint

const _AnyRefiner = Union{_VoleRefiner, _GapGroupRefiner}

# -------------------------------------------------------------------------
# Include submodules and helpers in dependency order
# -------------------------------------------------------------------------

include("Constraint.jl")      # module Constraint — pure data constructors
include("VoleRefiner.jl")     # module VoleRefiner — refiner constructors
include("internal/util.jl")   # _get_bounds, _process_constraints, etc.
include("internal/comms.jl")  # _vole_call, _solve, etc.
include("VoleFind.jl")        # module VoleFind — native interface
include("Wrapper.jl")         # top-level Vole.xxx functions

# -------------------------------------------------------------------------
# Exports
# -------------------------------------------------------------------------

export VoleFind, Constraint, VoleRefiner
export intersect, stabilizer, stabiliser, normalizer, normaliser
export centralizer, centraliser, is_conjugate, representative_action
export two_closure, canonical_perm, canonical_image
export automorphism_group, canonical_digraph, digraph_canonical_labelling
export isomorphism_digraphs, is_isomorphic_digraph

# -------------------------------------------------------------------------
# Initialisation
# -------------------------------------------------------------------------

function __init__()
    binary = _find_vole_binary()
    if isnothing(binary)
        @warn "Vole Rust binary not found. Run `using Pkg; Pkg.build(\"Vole\")` to build it."
    end
end

end # module Vole
