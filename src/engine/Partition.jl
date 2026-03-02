# Partition.jl — Ordered partition data structure for backtrack search.
# Port of rust/src/vole/partition_stack.rs
#
# Convention: all indices are 1-based (Julia-native).
# Points: 1..base_size (or 1..ext_size when extended).
# Positions: 1..ext_size  (flat array order).
# Cell ids: 1..n_cells (cells are numbered in order of creation).

# Sentinel used in splits[] to mark "this was extend(), not split_cell()"
const _SPLIT_EXTEND = typemax(Int)

mutable struct PartitionStack
    base_size::Int           # original domain size
    ext_size::Int            # current domain size (includes extended points)

    values::Vector{Int}      # position → point
    inv_values::Vector{Int}  # point → position

    marks::Vector{Int}       # position → cell_id

    cell_starts::Vector{Int}  # cell_id → first position (1-indexed)
    cell_lengths::Vector{Int} # cell_id → number of elements
    n_cells::Int              # current number of cells

    base_cells::Vector{Int}   # cell_ids containing base points, in creation order
    ext_cells::Vector{Int}    # all cell_ids, in creation order

    base_fixed::Vector{Int}        # cell_ids of singleton base cells, in creation order
    base_fixed_values::Vector{Int} # the single value in each such cell

    splits::Vector{Int}      # undo stack for split_cell! / extend!
    saved_depths::Vector{Int} # save/restore: saved ext_cells lengths
end

function PartitionStack(n::Int)
    @assert n > 1
    PartitionStack(
        n, n,
        collect(1:n), collect(1:n),
        fill(1, n),
        [1], [n], 1,
        [1], [1],
        Int[], Int[],
        Int[], Int[],
    )
end

# ─── accessors ────────────────────────────────────────────────────────────────

@inline base_domain_size(ps::PartitionStack) = ps.base_size
@inline ext_domain_size(ps::PartitionStack)  = ps.ext_size
@inline n_cells(ps::PartitionStack)          = ps.n_cells

@inline cell_values(ps::PartitionStack, cid::Int) =
    view(ps.values, ps.cell_starts[cid] : ps.cell_starts[cid] + ps.cell_lengths[cid] - 1)

@inline cell_of(ps::PartitionStack, pt::Int) = ps.marks[ps.inv_values[pt]]

@inline base_domain_fixed(ps::PartitionStack) =
    ps.base_size == length(ps.base_cells)

# ─── extend ───────────────────────────────────────────────────────────────────

"""Add `extra` new points to the domain; returns the new cell_id."""
function extend_partition!(ps::PartitionStack, extra::Int)
    @assert extra > 0
    cur = ps.ext_size
    new_cid = ps.n_cells + 1

    ps.ext_size += extra
    append!(ps.values,     cur+1:cur+extra)
    append!(ps.inv_values, cur+1:cur+extra)
    append!(ps.marks, fill(new_cid, extra))
    push!(ps.cell_starts,  cur + 1)
    push!(ps.cell_lengths, extra)
    push!(ps.ext_cells, new_cid)
    # NOT added to base_cells (extended points are not base points)
    ps.n_cells += 1

    push!(ps.splits, _SPLIT_EXTEND)
    new_cid
end

function _revert_extend!(ps::PartitionStack)
    extra = ps.cell_lengths[ps.n_cells]
    ps.ext_size -= extra
    resize!(ps.values,     ps.ext_size)
    resize!(ps.inv_values, ps.ext_size)
    resize!(ps.marks,      ps.ext_size)
    pop!(ps.cell_starts)
    pop!(ps.cell_lengths)
    pop!(ps.ext_cells)
    ps.n_cells -= 1
end

# ─── split / unsplit ──────────────────────────────────────────────────────────

"""
    split_cell!(ps, cid, pos)

Split cell `cid` at relative offset `pos` (1-indexed within the cell):
- cell `cid` keeps its first `pos` elements,
- a new cell gets the remaining `length - pos` elements.
"""
function split_cell!(ps::PartitionStack, cid::Int, pos::Int)
    @assert 0 < pos < ps.cell_lengths[cid]

    is_base = ps.values[ps.cell_starts[cid]] <= ps.base_size

    push!(ps.splits, cid)

    new_cid = ps.n_cells + 1
    new_start = ps.cell_starts[cid] + pos
    new_len   = ps.cell_lengths[cid] - pos

    ps.cell_lengths[cid] = pos
    push!(ps.cell_starts,  new_start)
    push!(ps.cell_lengths, new_len)
    ps.n_cells += 1

    # Update marks for the new cell
    @inbounds for p in new_start : new_start + new_len - 1
        ps.marks[p] = new_cid
    end

    if is_base
        push!(ps.base_cells, new_cid)
    end
    push!(ps.ext_cells, new_cid)

    # Track singleton base cells
    if is_base
        if new_len == 1
            push!(ps.base_fixed,        new_cid)
            push!(ps.base_fixed_values, ps.values[new_start])
        end
        if pos == 1
            push!(ps.base_fixed,        cid)
            push!(ps.base_fixed_values, ps.values[ps.cell_starts[cid]])
        end
    end
end

function unsplit_cell!(ps::PartitionStack)
    parent_cid = pop!(ps.splits)

    if parent_cid == _SPLIT_EXTEND
        _revert_extend!(ps)
        return
    end

    is_base = ps.values[ps.cell_starts[parent_cid]] <= ps.base_size

    if is_base; pop!(ps.base_cells); end
    pop!(ps.ext_cells)

    cell_start = pop!(ps.cell_starts)
    cell_len   = pop!(ps.cell_lengths)
    ps.n_cells -= 1

    @inbounds for p in cell_start : cell_start + cell_len - 1
        ps.marks[p] = parent_cid
    end

    if is_base
        if cell_len == 1
            pop!(ps.base_fixed_values)
            pop!(ps.base_fixed)
        end
        if ps.cell_lengths[parent_cid] == 1
            pop!(ps.base_fixed_values)
            pop!(ps.base_fixed)
        end
    end

    ps.cell_lengths[parent_cid] += cell_len
end

function _unsplit_cells_to!(ps::PartitionStack, target_ext_cells::Int)
    while length(ps.ext_cells) > target_ext_cells
        unsplit_cell!(ps)
    end
end

# ─── backtracking ─────────────────────────────────────────────────────────────

function ps_save_state!(ps::PartitionStack)
    push!(ps.saved_depths, length(ps.ext_cells))
end

function ps_restore_state!(ps::PartitionStack)
    target = pop!(ps.saved_depths)
    _unsplit_cells_to!(ps, target)
end

state_depth(ps::PartitionStack) = length(ps.saved_depths)

# ─── refine by function ───────────────────────────────────────────────────────

"""
    refine_cell_by!(ps, tracer, cid, f) → Bool

Sort cell `cid` by `f`, split at group boundaries, record trace events.
Returns `false` if the tracer says to backtrack.
"""
function refine_cell_by!(ps::PartitionStack, tracer, cid::Int, f)
    s = ps.cell_starts[cid]
    l = ps.cell_lengths[cid]
    l == 1 && return true

    cell_v = view(ps.values, s : s+l-1)

    # Check if all equal
    fv0 = f(cell_v[1])
    all_eq = true
    for i in 2:l
        if f(cell_v[i]) != fv0
            all_eq = false; break
        end
    end

    if all_eq
        h = _qhash(fv0)
        return tracer_add!(tracer, TE_nosplit(cid, h))
    end

    # Sort the cell
    sort!(cell_v, by=f)

    # Fix inv_values
    @inbounds for pos in s : s+l-1
        ps.inv_values[ps.values[pos]] = pos
    end

    # First-group NoSplit event
    h = _qhash(f(ps.values[s]))
    tracer_add!(tracer, TE_nosplit(cid, h)) || return false

    # Walk right-to-left, splitting at boundaries
    @inbounds for p in (l-1) : -1 : 1
        abs_p = s + p
        if f(ps.values[abs_p]) != f(ps.values[abs_p - 1])
            split_cell!(ps, cid, p)
            h2 = _qhash(f(ps.values[abs_p - 1]))
            tracer_add!(tracer, TE_split(cid, p, h2)) || return false
        end
    end

    tracer_add!(tracer, TE_end())
end

"""Refine all base cells by `f`."""
function refine_base_by!(ps::PartitionStack, tracer, f)
    pos = 1
    while pos <= length(ps.base_cells)
        cid = ps.base_cells[pos]
        refine_cell_by!(ps, tracer, cid, f) || return false
        pos += 1
    end
    true
end

"""Refine all extended cells (base + extra) by `f`."""
function refine_ext_by!(ps::PartitionStack, tracer, f)
    pos = 1
    while pos <= length(ps.ext_cells)
        cid = ps.ext_cells[pos]
        refine_cell_by!(ps, tracer, cid, f) || return false
        pos += 1
    end
    true
end

# ─── refine by digraph ────────────────────────────────────────────────────────

"""
Refine cells by graph structure, starting from `first_cell_idx` (index into ext_cells).
"""
function refine_by_digraph!(ps::PartitionStack, tracer, dg, first_cell_idx::Int)
    n = ps.ext_size
    cells_done = first_cell_idx

    while cells_done <= length(ps.ext_cells)
        seen_cells = Set{Int}()
        points = zeros(UInt64, n)

        while cells_done <= length(ps.ext_cells)
            cid = ps.ext_cells[cells_done]
            c_hash = UInt64(cid)  # hash of cell id
            for pt in cell_values(ps, cid)
                nbrs = digraph_neighbours(dg, pt)
                for (nbr, color) in nbrs
                    points[nbr] += c_hash * color
                    push!(seen_cells, ps.marks[ps.inv_values[nbr]])
                end
            end
            cells_done += 1
        end

        for sc in sort!(collect(seen_cells))
            refine_cell_by!(ps, tracer, sc, pt -> points[pt]) || return false
        end
    end
    true
end

function refine_by_digraph!(ps::PartitionStack, tracer, dg)
    refine_by_digraph!(ps, tracer, dg, 1)
end

# ─── extract permutation between two discrete partitions ──────────────────────

"""
    perm_between(lhs, rhs) → GAP permutation

Given two discrete partitions with the same domain, return the permutation p
such that `p(lhs.base_fixed_values[i]) = rhs.base_fixed_values[i]`.
"""
function perm_between(lhs::PartitionStack, rhs::PartitionStack)
    @assert length(lhs.base_cells) == lhs.base_size
    @assert length(rhs.base_cells) == rhs.base_size
    @assert lhs.base_size == rhs.base_size
    n = lhs.base_size
    perm = collect(1:n)
    for i in 1:n
        perm[lhs.base_fixed_values[i]] = rhs.base_fixed_values[i]
    end
    GAP.Globals.PermList(GAP.GapObj(perm))
end

# ─── display helpers ─────────────────────────────────────────────────────────

function ps_as_list_set(ps::PartitionStack)
    [sort(collect(cell_values(ps, cid))) for cid in ps.base_cells]
end
