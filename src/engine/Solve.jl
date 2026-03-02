# Solve.jl — Top-level entry points: constraint → refiners → search → GAP result.

# ─── Constraint types ─────────────────────────────────────────────────────────

abstract type AbstractConstraint end

struct StabilizeConstraint <: AbstractConstraint
    obj::Any
    action::AbstractAction
end

struct TransportConstraint <: AbstractConstraint
    source::Any
    target::Any
    action::AbstractAction
end

struct InGroupConstraint <: AbstractConstraint
    gap_group  # GAP group object
end

struct InCosetConstraint <: AbstractConstraint
    gap_coset  # GAP right coset object
end

struct NormalizeConstraint <: AbstractConstraint
    gap_group
end

struct CentralizeConstraint <: AbstractConstraint
    gap_elem   # GAP group or permutation
end

struct MovedPointsConstraint <: AbstractConstraint
    pts::Vector{Int}
end

struct LargestMovedPointConstraint <: AbstractConstraint
    k::Int
end

struct IsEvenConstraint <: AbstractConstraint end
struct IsOddConstraint  <: AbstractConstraint end
struct NoneConstraint   <: AbstractConstraint end

# VoleRefiner wrapper (already a Julia refiner or will be constructed)
struct RefinerConstraint <: AbstractConstraint
    refiner::AbstractRefiner
end

# ─── Convert constraint to refiner ───────────────────────────────────────────

function _gap_list_to_julia(gap_obj)
    # Convert GAP list to Julia Vector{Int}
    Vector{Int}(GAP.gap_to_julia(gap_obj))
end

function _stab_refiner(obj, ::OnPoints)
    pts = if obj isa Integer
        [Int(obj)]
    elseif obj isa AbstractVector
        _to_int_vec(obj)
    else
        [Int(GAP.gap_to_julia(obj))]
    end
    SetStabRefiner(sort(pts))
end
_stab_refiner(obj, ::OnSets)       = SetStabRefiner(sort(_to_int_vec(obj)))
_stab_refiner(obj, ::OnTuples)     = TupleStabRefiner(_to_int_vec(obj))
_stab_refiner(obj, ::OnSetsSets)   = SetSetStabRefiner(_to_int_vec_vec(obj))
_stab_refiner(obj, ::OnSetsTuples) = SetTupleStabRefiner(_to_int_vec_vec(obj))
_stab_refiner(obj, ::OnDigraphs)   = DigraphStabRefiner(_to_digraph(obj))

# OnPermuted: Permuted(list, perm) where new[i^perm] = list[i].
# Reduce to a tuple of set stabilizers, one per distinct value (sorted).
function _permuted_to_tuple_of_sets(obj)
    x = obj isa AbstractVector ? collect(Int, obj) : Vector{Int}(GAP.gap_to_julia(obj))
    vals = sort(unique(x))
    [sort([i for (i, xi) in enumerate(x) if xi == val]) for val in vals]
end

function _stab_refiner(obj, ::OnPermuted)
    tos = _permuted_to_tuple_of_sets(obj)
    AbstractRefiner[SetTransporterRefiner(s, s) for s in tos]
end

_constraint_to_refiner(c::StabilizeConstraint) = _stab_refiner(c.obj, c.action)

function _trans_refiner(src, tgt, ::OnPoints)
    pts = src isa Integer ? [Int(src)] :
          src isa AbstractVector ? _to_int_vec(src) : [Int(GAP.gap_to_julia(src))]
    ptt = tgt isa Integer ? [Int(tgt)] :
          tgt isa AbstractVector ? _to_int_vec(tgt) : [Int(GAP.gap_to_julia(tgt))]
    TupleTransporterRefiner(pts, ptt)
end
_trans_refiner(src, tgt, ::OnSets)       = SetTransporterRefiner(sort(_to_int_vec(src)), sort(_to_int_vec(tgt)))
_trans_refiner(src, tgt, ::OnTuples)     = TupleTransporterRefiner(_to_int_vec(src), _to_int_vec(tgt))
_trans_refiner(src, tgt, ::OnSetsSets)   = SetSetTransporterRefiner(_to_int_vec_vec(src), _to_int_vec_vec(tgt))
_trans_refiner(src, tgt, ::OnSetsTuples) = SetTupleTransporterRefiner(_to_int_vec_vec(src), _to_int_vec_vec(tgt))
_trans_refiner(src, tgt, ::OnDigraphs)   = DigraphTransporterRefiner(_to_digraph(src), _to_digraph(tgt))
function _trans_refiner(src, tgt, ::OnPermuted)
    x_src = src isa AbstractVector ? collect(Int, src) : Vector{Int}(GAP.gap_to_julia(src))
    x_tgt = tgt isa AbstractVector ? collect(Int, tgt) : Vector{Int}(GAP.gap_to_julia(tgt))
    sort(x_src) == sort(x_tgt) || return AbstractRefiner[_AlwaysFailRefiner()]
    tos_src = _permuted_to_tuple_of_sets(x_src)
    tos_tgt = _permuted_to_tuple_of_sets(x_tgt)
    AbstractRefiner[SetTransporterRefiner(s_src, s_tgt) for (s_src, s_tgt) in zip(tos_src, tos_tgt)]
end

_constraint_to_refiner(c::TransportConstraint) = _trans_refiner(c.source, c.target, c.action)

_constraint_to_refiner(c::InGroupConstraint)   = GapGroupRefiner(c.gap_group, :in_group)
_constraint_to_refiner(c::InCosetConstraint)   = GapGroupRefiner(c.gap_coset, :in_coset)
_constraint_to_refiner(c::NormalizeConstraint) = GapGroupRefiner(c.gap_group, :normalize)
_constraint_to_refiner(c::CentralizeConstraint) = GapGroupRefiner(c.gap_elem, :centralize)

function _constraint_to_refiner(c::MovedPointsConstraint)
    # Restrict to Sym(pts) — only move points in pts
    InSymmetricGrpRefiner(sort(c.pts))
end

function _constraint_to_refiner(c::LargestMovedPointConstraint)
    InSymmetricGrpRefiner(collect(1:c.k))
end

function _constraint_to_refiner(::IsEvenConstraint)
    ParityRefiner(true)
end

function _constraint_to_refiner(::IsOddConstraint)
    ParityRefiner(false)
end

function _constraint_to_refiner(::NoneConstraint)
    # A refiner that immediately causes backtrack
    _AlwaysFailRefiner()
end

function _constraint_to_refiner(c::RefinerConstraint)
    c.refiner
end

# Minimal "always fail" refiner
struct _AlwaysFailRefiner <: AbstractRefiner end
name(::_AlwaysFailRefiner) = "None"
is_group(::_AlwaysFailRefiner) = false
check(::_AlwaysFailRefiner, ::Any) = false
any_image(::_AlwaysFailRefiner, ::Any, ::Side) = nothing
any_compare(::_AlwaysFailRefiner, ::Any, ::Any) = 0
refine_begin!(::_AlwaysFailRefiner, ::DomainState, ::Side) = false

# ─── Domain size inference ────────────────────────────────────────────────────

function _constraint_max_point(c::StabilizeConstraint)
    _obj_max_point(c.obj, c.action)
end
function _constraint_max_point(c::TransportConstraint)
    max(_obj_max_point(c.source, c.action), _obj_max_point(c.target, c.action))
end
function _constraint_max_point(c::InGroupConstraint)
    _gap_largest_moved_point(c.gap_group)
end
function _constraint_max_point(c::InCosetConstraint)
    _gap_largest_moved_point(c.gap_coset)
end
function _constraint_max_point(c::NormalizeConstraint)
    _gap_largest_moved_point(c.gap_group)
end
function _constraint_max_point(c::CentralizeConstraint)
    _gap_largest_moved_point(c.gap_elem)
end
function _constraint_max_point(c::MovedPointsConstraint)
    isempty(c.pts) ? 1 : maximum(c.pts)
end
function _constraint_max_point(c::LargestMovedPointConstraint)
    c.k
end
function _constraint_max_point(::IsEvenConstraint)
    2
end
function _constraint_max_point(::IsOddConstraint)
    2
end
function _constraint_max_point(::NoneConstraint)
    2
end
function _constraint_max_point(c::RefinerConstraint)
    refiner_max_point(c.refiner)
end

function _obj_max_point(obj, ::OnPoints)
    obj isa Integer && return Int(obj)
    obj isa AbstractVector && return isempty(obj) ? 1 : maximum(Int, obj)
    return Int(GAP.gap_to_julia(obj))
end
function _obj_max_point(obj, ::Union{OnSets,OnTuples})
    v = _to_int_vec(obj)
    isempty(v) && return 1
    maximum(v)
end
function _obj_max_point(obj, ::Union{OnSetsSets,OnSetsTuples})
    vv = _to_int_vec_vec(obj)
    isempty(vv) && return 1
    max(1, maximum(isempty(v) ? 0 : maximum(v) for v in vv))
end
function _obj_max_point(obj, ::OnDigraphs)
    _to_digraph(obj).n
end
function _obj_max_point(obj, ::OnPermuted)
    obj isa AbstractVector && return max(length(obj), 1)
    max(Int(GAP.gap_to_julia(GAP.Globals.Length(obj))), 1)
end

function _gap_largest_moved_point(gap_obj)
    isnothing(gap_obj) && return 2
    try
        lmp = GAP.Globals.LargestMovedPoint(gap_obj)
        return Int(GAP.gap_to_julia(lmp))
    catch
        return 2
    end
end

# ─── Type conversion helpers ─────────────────────────────────────────────────

function _to_int_vec(obj)
    obj isa Vector{Int} && return obj
    obj isa AbstractVector && return collect(Int, obj)
    # GAP object
    Vector{Int}(GAP.gap_to_julia(obj))
end

function _to_int_vec_vec(obj)
    obj isa Vector{Vector{Int}} && return obj
    # Try Julia vector of vectors
    obj isa AbstractVector && return [_to_int_vec(inner) for inner in obj]
    # GAP object
    outer = GAP.gap_to_julia(obj)
    [Vector{Int}(GAP.gap_to_julia(inner)) for inner in outer]
end

function _to_digraph(obj)
    obj isa Digraph && return obj
    obj isa AbstractVector && return digraph_from_adj([_to_int_vec(row) for row in obj])
    # GAP Digraph object — OutNeighbours(D) returns all adjacency lists at once
    n = Int(GAP.gap_to_julia(GAP.Globals.DigraphNrVertices(obj)))
    all_nbrs = GAP.Globals.OutNeighbours(obj)
    adj = [Vector{Int}(GAP.gap_to_julia(all_nbrs[i])) for i in 1:n]
    digraph_from_adj(adj)
end

# ─── Build search state ───────────────────────────────────────────────────────

"""
Build a SearchState from a list of constraints/refiners.
`n` is the domain size (auto-detected if 0).
"""
function _build_state(constraints, n::Int = 0)
    # Determine domain size
    if n == 0
        n = max(2, maximum(_constraint_max_point(c) for c in constraints; init=2))
    end

    # The first refiner is always InSymmetricGroup(1..n)
    # (unless one of the constraints overrides it with an InGroup constraint)
    first_refiner = InSymmetricGrpRefiner(collect(1:n))

    refiners = AbstractRefiner[first_refiner]
    for c in constraints
        r = _constraint_to_refiner(c)
        if r isa AbstractVector
            append!(refiners, r)
        else
            push!(refiners, r)
        end
    end

    ds   = DomainState(n)
    rs   = RefinerStore(refiners)
    sols = Solutions(n)

    SearchState(ds, rs, sols)
end

# ─── Result conversion ────────────────────────────────────────────────────────

"""Build a GAP group from a list of generator permutations (already GAP objects)."""
function _build_gap_group(n::Int, perms)
    if isempty(perms)
        return GAP.Globals.TrivialSubgroup(GAP.Globals.SymmetricGroup(n))
    end
    GAP.Globals.Group(GAP.GapObj(perms))
end

"""Build a GAP right coset from a group and a representative permutation."""
function _build_gap_coset(n::Int, group_perms, rep)
    GAP.Globals.RightCoset(_build_gap_group(n, group_perms), rep)
end

# ─── Top-level solve functions ────────────────────────────────────────────────

"""
    vole_group(constraints...; n=0) → GAP group or nothing

Find the group of permutations satisfying all constraints.
"""
function vole_group(constraints...; n::Int = 0)
    ss = _build_state(collect(constraints), n)
    simple_group_search!(ss)
    _build_gap_group(ss.domain.partition.base_size, ss.solutions.sols)
end

"""
    vole_representative(constraints...; n=0) → GAP perm or nothing

Find a single permutation satisfying all constraints, or `nothing`.
"""
function vole_representative(constraints...; n::Int = 0)
    ss = _build_state(collect(constraints), n)
    simple_coset_search!(ss; find_single = true)
    isempty(ss.solutions.sols) && return nothing
    ss.solutions.sols[1]
end

"""
    vole_coset(constraints...; n=0) → GAP right coset or nothing

Find the right coset of permutations satisfying all constraints, or `nothing`.
"""
function vole_coset(constraints...; n::Int = 0)
    ss = _build_state(collect(constraints), n)
    simple_coset_search!(ss; find_single = false)
    isempty(ss.solutions.sols) && return nothing
    rep = ss.solutions.sols[1]
    _build_gap_coset(ss.domain.partition.base_size, ss.solutions.sols, rep)
end

"""
    vole_canonical(G_constraint, constraints...; n=0)
        → (group=GAP_group, canonical=GAP_perm)

Find the canonical permutation and automorphism group.
"""
function vole_canonical(first_constraint, constraints...; n::Int = 0)
    all_constraints = [first_constraint, collect(constraints)...]
    ss = _build_state(all_constraints, n)
    simple_group_search!(ss; want_canonical = true)

    aut_group = _build_gap_group(ss.domain.partition.base_size, ss.solutions.sols)

    can_perm = if ss.solutions.canonical !== nothing
        ss.solutions.canonical.perm
    else
        GAP.Globals.One(GAP.Globals.SymmetricGroup(ss.domain.partition.base_size))
    end

    (group = aut_group, canonical = can_perm)
end
