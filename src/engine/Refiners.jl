# Refiners.jl — Refiner interface, DomainState, and all built-in refiner types.
# Port of rust/src/vole/refiners/{mod,simple,symmetricgrp,digraph,gaprefiner}.rs
#       and rust/src/vole/domain_state.rs

# ─── Side ────────────────────────────────────────────────────────────────────

@enum Side Left Right

# ─── DomainState ─────────────────────────────────────────────────────────────

mutable struct DomainState
    partition::PartitionStack
    rbase_partition::Union{PartitionStack, Nothing}

    tracer::Tracer
    dstack::DigraphStack
    rbase_dstack::Union{DigraphStack, Nothing}
    dstack_cells_refined::Int    # how many ext_cells have been refined against dstack

    rbase_branch_vals::Vector{Int}

    # save/restore for dstack_cells_refined
    dcr_stack::Vector{Int}
end

function DomainState(n::Int)
    DomainState(
        PartitionStack(n), nothing,
        Tracer(), DigraphStack(n), nothing, 0,
        Int[],
        Int[],
    )
end

function ds_save_state!(ds::DomainState)
    ps_save_state!(ds.partition)
    tracer_save_state!(ds.tracer)
    dstack_save_state!(ds.dstack)
    push!(ds.dcr_stack, ds.dstack_cells_refined)
end

function ds_restore_state!(ds::DomainState)
    ps_restore_state!(ds.partition)
    tracer_restore_state!(ds.tracer)
    dstack_restore_state!(ds.dstack)
    ds.dstack_cells_refined = pop!(ds.dcr_stack)
end

state_depth(ds::DomainState) = length(ds.dcr_stack)

function ds_has_rbase(ds::DomainState)
    ds.rbase_partition !== nothing
end

function ds_push_rbase_branch_val!(ds::DomainState, v::Int)
    push!(ds.rbase_branch_vals, v)
end

function ds_add_invariant!(ds::DomainState, val)
    tracer_add!(ds.tracer, TE_fact(_qhash(val)))
end

function ds_refine_cell_by!(ds::DomainState, cid::Int, f)
    refine_cell_by!(ds.partition, ds.tracer, cid, f)
end

function ds_refine_base_by!(ds::DomainState, f)
    refine_base_by!(ds.partition, ds.tracer, f)
end

function ds_refine_ext_by!(ds::DomainState, f)
    refine_ext_by!(ds.partition, ds.tracer, f)
end

function ds_extend_partition!(ds::DomainState, extra::Int)
    cid = extend_partition!(ds.partition, extra)
    ds.dstack_cells_refined = 0  # need to re-refine from beginning
    cid
end

function ds_add_graph!(ds::DomainState, dg::Digraph)
    dstack_add_graph!(ds.dstack, dg)
    ds.dstack_cells_refined = 0
end

function ds_refine_graphs!(ds::DomainState)
    dg = dstack_digraph(ds.dstack)
    result = refine_by_digraph!(ds.partition, ds.tracer, dg, ds.dstack_cells_refined + 1)
    ds.dstack_cells_refined = length(ds.partition.ext_cells)
    return result
end

function ds_snapshot_rbase!(ds::DomainState, rs)
    @assert ds.rbase_partition === nothing
    ds.rbase_partition = deepcopy(ds.partition)
    ds.rbase_dstack    = deepcopy(ds.dstack)
    rs_snapshot_rbase!(rs, ds)
end

# ─── Refiner abstract type ───────────────────────────────────────────────────

abstract type AbstractRefiner end

# Default no-op implementations
refine_begin!(r::AbstractRefiner, ds::DomainState, side::Side)          = true
refine_fixed_points!(r::AbstractRefiner, ds::DomainState, side::Side)   = true
refine_changed_cells!(r::AbstractRefiner, ds::DomainState, side::Side)  = true
solution_found!(r::AbstractRefiner, perm::Vector{Int})                  = nothing
snapshot_rbase!(r::AbstractRefiner, ds::DomainState)                    = nothing
refiner_save_state!(r::AbstractRefiner)                                  = nothing
refiner_restore_state!(r::AbstractRefiner)                               = nothing
refiner_state_depth(r::AbstractRefiner)                                  = 0

# Must be implemented by each refiner:
# name(r) → String
# is_group(r) → Bool
# check(r, perm) → Bool
# any_image(r, perm, side) → Any
# any_compare(r, lhs, rhs) → Int  (-1, 0, 1)

# ─── Parity helpers ──────────────────────────────────────────────────────────

"""Compute the sign (+1 or -1) of a permutation given as a 1-indexed vector."""
function _perm_sign(perm::Vector{Int})
    n = length(perm)
    visited = falses(n)
    sign = 1
    for i in 1:n
        if !visited[i]
            cycle_len = 0
            j = i
            while !visited[j]
                visited[j] = true
                j = perm[j]
                cycle_len += 1
            end
            # A k-cycle contributes (-1)^(k-1)
            iseven(cycle_len) && (sign = -sign)
        end
    end
    sign
end

# ─── ParityRefiner ────────────────────────────────────────────────────────────

"""Refiner that restricts to even (is_even=true) or odd (is_even=false) permutations."""
struct ParityRefiner <: AbstractRefiner
    is_even::Bool
end

name(r::ParityRefiner) = r.is_even ? "IsEven" : "IsOdd"
is_group(r::ParityRefiner) = r.is_even  # Alt(n) is a group; odd perms are a coset
function check(r::ParityRefiner, perm::Vector{Int})
    s = _perm_sign(perm)
    r.is_even ? (s == 1) : (s == -1)
end
any_image(::ParityRefiner, perm::Vector{Int}, ::Side) = nothing
any_compare(::ParityRefiner, l, r2) = 0
refine_begin!(::ParityRefiner, ::DomainState, ::Side) = true  # no partition splitting

refiner_max_point(::ParityRefiner) = 2

# ─── InSymmetricGrpRefiner ────────────────────────────────────────────────────

struct InSymmetricGrpRefiner <: AbstractRefiner
    set::Vector{Int}  # sorted set of points (1-indexed)
end

name(r::InSymmetricGrpRefiner)  = "InSymmetricGroup($(r.set))"
is_group(r::InSymmetricGrpRefiner) = true

function check(r::InSymmetricGrpRefiner, perm::Vector{Int})
    s = Set(r.set)
    n = length(perm)
    for i in 1:n
        pi = perm[i]
        if i in s
            (pi in s) || return false
        else
            pi == i  || return false
        end
    end
    true
end

function any_image(r::InSymmetricGrpRefiner, perm::Vector{Int}, ::Side)
    sort!([_apply_perm(perm, x) for x in r.set])
end
any_compare(::InSymmetricGrpRefiner, l, r2) = l < r2 ? -1 : l > r2 ? 1 : 0

function refine_begin!(r::InSymmetricGrpRefiner, ds::DomainState, ::Side)
    s = Set(r.set)
    ds_refine_base_by!(ds, x -> (x in s) ? 0 : x + 1)  # 0 for in-set, x+1 otherwise
end

# ─── SetTransporterRefiner ────────────────────────────────────────────────────

struct SetTransporterRefiner <: AbstractRefiner
    set_l::Vector{Int}  # sorted
    set_r::Vector{Int}  # sorted
end

SetStabRefiner(s::Vector{Int}) = SetTransporterRefiner(sort(s), sort(s))

name(r::SetTransporterRefiner) = is_group(r) ? "SetStab($(r.set_l))" :
                                                "SetTransporter($(r.set_l)→$(r.set_r))"
is_group(r::SetTransporterRefiner) = r.set_l === r.set_r || r.set_l == r.set_r

function check(r::SetTransporterRefiner, perm::Vector{Int})
    s_r = Set(r.set_r)
    all((_apply_perm(perm, x) in s_r) for x in r.set_l)
end

function any_image(r::SetTransporterRefiner, perm::Vector{Int}, side::Side)
    s = side == Left ? r.set_l : r.set_r
    sort!([_apply_perm(perm, x) for x in s])
end
any_compare(::SetTransporterRefiner, l, r2) = l < r2 ? -1 : l > r2 ? 1 : 0

function refine_begin!(r::SetTransporterRefiner, ds::DomainState, side::Side)
    s = side == Left ? r.set_l : r.set_r
    s_set = Set(s)
    ds_add_invariant!(ds, length(s)) || return false
    ds_refine_base_by!(ds, x -> (x in s_set))
end

# ─── TupleTransporterRefiner ──────────────────────────────────────────────────

struct TupleTransporterRefiner <: AbstractRefiner
    tuple_l::Vector{Int}
    tuple_r::Vector{Int}
    tmap_l::Dict{Int,Int}  # value → position in tuple_l
    tmap_r::Dict{Int,Int}
end

function TupleTransporterRefiner(tl::Vector{Int}, tr::Vector{Int})
    tmap_l = Dict(v => i for (i, v) in enumerate(tl))
    tmap_r = Dict(v => i for (i, v) in enumerate(tr))
    TupleTransporterRefiner(tl, tr, tmap_l, tmap_r)
end
TupleStabRefiner(t::Vector{Int}) = TupleTransporterRefiner(t, t)

name(r::TupleTransporterRefiner) = is_group(r) ? "TupleStab($(r.tuple_l))" :
                                                   "TupleTransporter($(r.tuple_l)→$(r.tuple_r))"
is_group(r::TupleTransporterRefiner) = r.tuple_l == r.tuple_r

function check(r::TupleTransporterRefiner, perm::Vector{Int})
    length(r.tuple_l) == length(r.tuple_r) || return false
    all(_apply_perm(perm, r.tuple_l[i]) == r.tuple_r[i] for i in eachindex(r.tuple_l))
end

function any_image(r::TupleTransporterRefiner, perm::Vector{Int}, side::Side)
    t = side == Left ? r.tuple_l : r.tuple_r
    [_apply_perm(perm, x) for x in t]
end
any_compare(::TupleTransporterRefiner, l, r2) = l < r2 ? -1 : l > r2 ? 1 : 0

function refine_begin!(r::TupleTransporterRefiner, ds::DomainState, side::Side)
    tmap = side == Left ? r.tmap_l : r.tmap_r
    tlen = side == Left ? length(r.tuple_l) : length(r.tuple_r)
    ds_add_invariant!(ds, tlen) || return false
    ds_refine_base_by!(ds, x -> get(tmap, x, 0))
end

# ─── SetSetTransporterRefiner ─────────────────────────────────────────────────

struct SetSetTransporterRefiner <: AbstractRefiner
    ss_l::Vector{Vector{Int}}  # sorted sets, sorted lexicographically
    ss_r::Vector{Vector{Int}}
end

SetSetStabRefiner(ss::Vector{Vector{Int}}) =
    SetSetTransporterRefiner(_sort_set_of_sets(ss), _sort_set_of_sets(ss))

function _sort_set_of_sets(ss)
    [sort(s) for s in sort([sort(s) for s in ss])]
end

name(r::SetSetTransporterRefiner) = is_group(r) ? "SetSetStab" : "SetSetTransporter"
is_group(r::SetSetTransporterRefiner) = r.ss_l == r.ss_r

function check(r::SetSetTransporterRefiner, perm::Vector{Int})
    length(r.ss_l) == length(r.ss_r) || return false
    img   = Set([sort([_apply_perm(perm, x) for x in s]) for s in r.ss_l])
    img_r = Set([sort(s) for s in r.ss_r])
    img == img_r
end

function any_image(r::SetSetTransporterRefiner, perm::Vector{Int}, side::Side)
    ss = side == Left ? r.ss_l : r.ss_r
    sorted_ss = sort!([sort!([_apply_perm(perm, x) for x in s]) for s in ss])
    sorted_ss
end
any_compare(::SetSetTransporterRefiner, l, r2) = l < r2 ? -1 : l > r2 ? 1 : 0

function refine_begin!(r::SetSetTransporterRefiner, ds::DomainState, side::Side)
    ss = side == Left ? r.ss_l : r.ss_r
    ds_add_invariant!(ds, length(ss)) || return false
    isempty(ss) && return true

    base = base_domain_size(ds.partition)
    extended = ext_domain_size(ds.partition)
    new_cid = ds_extend_partition!(ds, length(ss))

    n_total = extended + length(ss)
    v = [Int[] for _ in 1:n_total]
    for (s_idx, s) in enumerate(ss)
        for val in s
            @assert val <= base
            push!(v[val], extended + s_idx)
        end
    end
    ds_add_graph!(ds, digraph_from_adj(v))
    true
end

# ─── SetTupleTransporterRefiner ───────────────────────────────────────────────

struct SetTupleTransporterRefiner <: AbstractRefiner
    st_l::Vector{Vector{Int}}
    st_r::Vector{Vector{Int}}
end

SetTupleStabRefiner(st::Vector{Vector{Int}}) =
    SetTupleTransporterRefiner(_sort_by_lex(st), _sort_by_lex(st))

_sort_by_lex(st) = sort(st)

name(r::SetTupleTransporterRefiner) = is_group(r) ? "SetTupleStab" : "SetTupleTransporter"
is_group(r::SetTupleTransporterRefiner) = r.st_l == r.st_r

function check(r::SetTupleTransporterRefiner, perm::Vector{Int})
    length(r.st_l) == length(r.st_r) || return false
    img = Set([([_apply_perm(perm, x) for x in t]) for t in r.st_l])
    img_r = Set(r.st_r)
    img == img_r
end

function any_image(r::SetTupleTransporterRefiner, perm::Vector{Int}, side::Side)
    st = side == Left ? r.st_l : r.st_r
    sort!([[_apply_perm(perm, x) for x in t] for t in st])
end
any_compare(::SetTupleTransporterRefiner, l, r2) = l < r2 ? -1 : l > r2 ? 1 : 0

function refine_begin!(r::SetTupleTransporterRefiner, ds::DomainState, side::Side)
    st = side == Left ? r.st_l : r.st_r
    ds_add_invariant!(ds, length(st)) || return false
    isempty(st) && return true

    base = base_domain_size(ds.partition)
    extended = ext_domain_size(ds.partition)
    extra = sum(length(t) for t in st)
    extra == 0 && return true

    n_total = extended + extra
    colouring = zeros(Int, n_total)
    graph = [Int[] for _ in 1:n_total]

    new_vert = extended
    for t in st
        for (pos, val) in enumerate(t)
            @assert val <= base
            new_vert += 1
            colouring[new_vert] = pos
            push!(graph[val], new_vert)
            if pos > 1
                push!(graph[new_vert], new_vert - 1)
            end
        end
    end
    @assert new_vert == n_total

    new_cid = ds_extend_partition!(ds, extra)
    ds_refine_cell_by!(ds, new_cid, x -> colouring[x]) || return false
    ds_add_graph!(ds, digraph_from_adj(graph))
    true
end

# ─── DigraphTransporterRefiner ───────────────────────────────────────────────

struct DigraphTransporterRefiner <: AbstractRefiner
    dg_l::Digraph
    dg_r::Digraph
end

DigraphStabRefiner(dg::Digraph) = DigraphTransporterRefiner(dg, dg)

name(r::DigraphTransporterRefiner) = is_group(r) ? "DigraphStab" : "DigraphTransporter"
is_group(r::DigraphTransporterRefiner) = r.dg_l === r.dg_r || r.dg_l == r.dg_r

function check(r::DigraphTransporterRefiner, perm::Vector{Int})
    # Check that perm maps dg_l to dg_r
    for i in 1:r.dg_l.n
        i_img = _apply_perm(perm, i)
        for (target, colour) in r.dg_l.edges[i]
            t_img = _apply_perm(perm, target)
            get(r.dg_r.edges[i_img], t_img, UInt64(0)) == colour || return false
        end
    end
    true
end

function any_image(r::DigraphTransporterRefiner, perm::Vector{Int}, side::Side)
    dg = side == Left ? r.dg_l : r.dg_r
    digraph_apply_perm(dg, perm)
end
any_compare(::DigraphTransporterRefiner, l, r2) = l < r2 ? -1 : l > r2 ? 1 : 0

function refine_begin!(r::DigraphTransporterRefiner, ds::DomainState, side::Side)
    dg = side == Left ? r.dg_l : r.dg_r
    ds_add_graph!(ds, dg)
    true
end

# ─── GapGroupRefiner ─────────────────────────────────────────────────────────
#
# Handles in_group / in_coset / normalize / centralize constraints via direct
# GAP.jl in-process calls (no subprocess spawning).

# Convert Julia perm vector to GAP permutation object
_to_gap_perm(perm::Vector{Int}) = GAP.Globals.PermList(GAP.GapObj(perm))

# Compute orbit labels: labels[pt] = orbit index for G acting on 1..n.
# Uses a pure-Julia BFS from generators so it works for any GAP group type.
# Returns all-same labels (trivial, no refinement) if generators cannot be obtained.
function _gap_orbit_labels(G, n)
    gens = try
        gap_gens = GAP.Globals.GeneratorsOfGroup(G)
        [Vector{Int}(GAP.gap_to_julia(GAP.Globals.ListPerm(g, GAP.GapObj(n))))
         for g in gap_gens]
    catch
        return ones(Int, n)
    end
    labels = zeros(Int, n)
    orbit_idx = 0
    for start in 1:n
        labels[start] != 0 && continue
        orbit_idx += 1
        queue = [start]
        labels[start] = orbit_idx
        while !isempty(queue)
            pt = popfirst!(queue)
            for gen in gens
                img = gen[pt]
                if labels[img] == 0
                    labels[img] = orbit_idx
                    push!(queue, img)
                end
            end
        end
    end
    labels
end

# Compute cycle labels: labels[pt] = cycle length for permutation gap_perm on 1..n.
# Points in cycles of the same length get the same label, so all fixed points share
# a label and all points in k-cycles share a label.
function _gap_cycle_labels(gap_perm, n)
    perm_list = GAP.Globals.ListPerm(gap_perm, GAP.GapObj(n))
    perm_vec = Vector{Int}(GAP.gap_to_julia(perm_list))
    labels = zeros(Int, n)
    visited = falses(n)
    for start in 1:n
        visited[start] && continue
        cycle = Int[]
        j = start
        while !visited[j]
            visited[j] = true
            push!(cycle, j)
            j = perm_vec[j]
        end
        for pt in cycle
            labels[pt] = length(cycle)
        end
    end
    labels
end

mutable struct GapGroupRefiner <: AbstractRefiner
    kind::Symbol   # :in_group | :in_coset | :normalize | :centralize
    gap_obj::Any   # GAP group, coset, or permutation element
    depth::Int
end

GapGroupRefiner(gap_obj, kind::Symbol) = GapGroupRefiner(kind, gap_obj, 0)

name(r::GapGroupRefiner)     = "GapGroup($(r.kind))"
is_group(r::GapGroupRefiner) = r.kind != :in_coset

function check(r::GapGroupRefiner, perm::Vector{Int})
    gap_perm = _to_gap_perm(perm)
    if r.kind == :in_group || r.kind == :in_coset
        Bool(gap_perm in r.gap_obj)
    elseif r.kind == :normalize
        Bool(GAP.Globals.ConjugateSubgroup(r.gap_obj, gap_perm) == r.gap_obj)
    elseif r.kind == :centralize
        if Bool(GAP.Globals.IsGroup(r.gap_obj))
            all(Bool(gen ^ gap_perm == gen)
                for gen in GAP.Globals.GeneratorsOfGroup(r.gap_obj))
        else
            Bool(r.gap_obj ^ gap_perm == r.gap_obj)
        end
    else
        true
    end
end

function refine_begin!(r::GapGroupRefiner, ds::DomainState, side::Side)
    n = base_domain_size(ds.partition)
    labels = if r.kind == :in_group || r.kind == :normalize
        _gap_orbit_labels(r.gap_obj, n)
    elseif r.kind == :in_coset
        G = try GAP.Globals.ActingDomain(r.gap_obj) catch; nothing end
        G === nothing ? ones(Int, n) : _gap_orbit_labels(G, n)
    elseif r.kind == :centralize
        if Bool(GAP.Globals.IsGroup(r.gap_obj))
            _gap_orbit_labels(r.gap_obj, n)
        else
            _gap_cycle_labels(r.gap_obj, n)
        end
    else
        return true
    end
    # If all orbit/cycle labels are distinct every point is its own singleton —
    # this only happens for the trivial group acting on the domain.  Refining in
    # this case would reverse the canonical ordering established by other refiners,
    # so we skip it.
    allunique(labels) && return true
    ds_refine_base_by!(ds, pt -> labels[pt]) || return false
    true
end

any_image(r::GapGroupRefiner, perm::Vector{Int}, ::Side) = perm
any_compare(::GapGroupRefiner, l, r2) = l == r2 ? 0 : l < r2 ? -1 : 1
refiner_save_state!(r::GapGroupRefiner)    = (r.depth += 1)
refiner_restore_state!(r::GapGroupRefiner) = (r.depth -= 1)
refiner_state_depth(r::GapGroupRefiner)    = r.depth

# ─── refiner_max_point ───────────────────────────────────────────────────────
# Return the largest point referenced by a refiner (for domain-size inference).

refiner_max_point(::AbstractRefiner) = 2
refiner_max_point(r::InSymmetricGrpRefiner) = isempty(r.set) ? 2 : maximum(r.set)
refiner_max_point(r::SetTransporterRefiner) =
    max(isempty(r.set_l) ? 2 : maximum(r.set_l),
        isempty(r.set_r) ? 2 : maximum(r.set_r))
refiner_max_point(r::TupleTransporterRefiner) =
    max(isempty(r.tuple_l) ? 2 : maximum(r.tuple_l),
        isempty(r.tuple_r) ? 2 : maximum(r.tuple_r))
function refiner_max_point(r::SetSetTransporterRefiner)
    mx = 2
    for s in r.ss_l; isempty(s) || (mx = max(mx, maximum(s))); end
    for s in r.ss_r; isempty(s) || (mx = max(mx, maximum(s))); end
    mx
end
function refiner_max_point(r::SetTupleTransporterRefiner)
    mx = 2
    for t in r.st_l; isempty(t) || (mx = max(mx, maximum(t))); end
    for t in r.st_r; isempty(t) || (mx = max(mx, maximum(t))); end
    mx
end
refiner_max_point(r::DigraphTransporterRefiner) = max(r.dg_l.n, r.dg_r.n)
function refiner_max_point(r::GapGroupRefiner)
    try
        Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(r.gap_obj)))
    catch
        2
    end
end

# ─── RefinerStore ─────────────────────────────────────────────────────────────

mutable struct RefinerStore
    refiners::Vector{AbstractRefiner}
    base_fixed_seen::Vector{Int}  # per refiner: last base_fixed count seen
    cells_seen::Vector{Int}       # per refiner: last base_cells count seen
    depth::Int                    # save/restore depth

    # Backtracking stacks for base_fixed_seen and cells_seen
    bfs_stack::Vector{Vector{Int}}
    cs_stack::Vector{Vector{Int}}
end

function RefinerStore(refiners::Vector{<:AbstractRefiner})
    n = length(refiners)
    RefinerStore(
        Vector{AbstractRefiner}(refiners),
        zeros(Int, n), zeros(Int, n),
        0,
        Vector{Int}[], Vector{Int}[],
    )
end

function rs_init_refine!(rs::RefinerStore, ds::DomainState, side::Side)
    for (i, r) in enumerate(rs.refiners)
        rs.base_fixed_seen[i] = length(ds.partition.base_fixed)
        rs.cells_seen[i]      = length(ds.partition.base_cells)
        refine_begin!(r, ds, side) || return false
    end
    rs_do_refine!(rs, ds, side)
end

function rs_do_refine!(rs::RefinerStore, ds::DomainState, side::Side)
    while true
        init_fixed = length(ds.partition.base_fixed)

        for (i, r) in enumerate(rs.refiners)
            fp = length(ds.partition.base_fixed)
            if fp > rs.base_fixed_seen[i]
                rs.base_fixed_seen[i] = fp
                refine_fixed_points!(r, ds, side) || return false
            end
        end

        init_cells = length(ds.partition.base_cells)

        for (i, r) in enumerate(rs.refiners)
            nc = length(ds.partition.base_cells)
            if nc > rs.cells_seen[i]
                rs.cells_seen[i] = nc
                refine_changed_cells!(r, ds, side) || return false
            end
        end

        ds_refine_graphs!(ds) || return false

        if length(ds.partition.base_fixed) == init_fixed &&
           length(ds.partition.base_cells) == init_cells
            # No progress
            return tracer_add!(ds.tracer, TE_endrefine())
        end
    end
end

function rs_check_all(rs::RefinerStore, perm::Vector{Int})
    all(check(r, perm) for r in rs.refiners)
end

function rs_snapshot_rbase!(rs::RefinerStore, ds::DomainState)
    for r in rs.refiners
        snapshot_rbase!(r, ds)
    end
end

function rs_save_state!(rs::RefinerStore)
    push!(rs.bfs_stack, copy(rs.base_fixed_seen))
    push!(rs.cs_stack,  copy(rs.cells_seen))
    for r in rs.refiners
        refiner_save_state!(r)
    end
    rs.depth += 1
end

function rs_restore_state!(rs::RefinerStore)
    rs.base_fixed_seen = pop!(rs.bfs_stack)
    rs.cells_seen      = pop!(rs.cs_stack)
    for r in rs.refiners
        refiner_restore_state!(r)
    end
    rs.depth -= 1
end

state_depth(rs::RefinerStore) = rs.depth

"""Get canonical images (skip first refiner, which is the in-group)."""
function rs_canonical_images(rs::RefinerStore, perm::Vector{Int})
    Any[any_image(r, perm, Left) for r in Iterators.drop(rs.refiners, 1)]
end

"""Check if perm gives a strictly smaller canonical image than `prev`."""
function rs_smaller_canonical_image(rs::RefinerStore, perm::Vector{Int}, prev)
    img = rs_canonical_images(rs, perm)
    for (i, r) in enumerate(Iterators.drop(rs.refiners, 1))
        cmp = any_compare(r, img[i], prev[i])
        cmp == -1 && return img   # strictly smaller
        cmp ==  1 && return nothing  # strictly larger
        # equal: continue
    end
    nothing  # identical — not strictly smaller
end

# ─── Permutation helpers ─────────────────────────────────────────────────────

"""Apply perm (1-indexed, may be shorter than domain) to point x."""
@inline function _apply_perm(perm::Vector{Int}, x::Int)
    x <= length(perm) ? perm[x] : x
end

"""Identity permutation of size n."""
@inline _id_perm(n::Int) = collect(1:n)

"""Compose permutations: (f ∘ g)(x) = f(g(x))."""
function _compose_perm(f::Vector{Int}, g::Vector{Int})
    n = max(length(f), length(g))
    [_apply_perm(f, _apply_perm(g, x)) for x in 1:n]
end

"""Inverse permutation."""
function _inv_perm(p::Vector{Int})
    n = length(p)
    inv = collect(1:n)
    for (i, v) in enumerate(p)
        inv[v] = i
    end
    inv
end
