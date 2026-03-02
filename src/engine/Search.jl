# Search.jl — Backtrack search algorithms.
# Port of rust/src/vole/search/mod.rs and rust/src/vole/search/checkers.rs

# ─── SearchState ─────────────────────────────────────────────────────────────

mutable struct SearchState
    domain::DomainState
    refiners::RefinerStore
    solutions::Solutions
end

function ss_save_state!(ss::SearchState)
    ds_save_state!(ss.domain)
    rs_save_state!(ss.refiners)
end

function ss_restore_state!(ss::SearchState)
    ds_restore_state!(ss.domain)
    rs_restore_state!(ss.refiners)
end

# ─── cell selector ───────────────────────────────────────────────────────────

"""Select the smallest non-singleton base cell to branch on."""
function _select_branching_cell(ss::SearchState)
    ps = ss.domain.partition
    best_cid  = 0
    best_size = typemax(Int)
    for cid in ps.base_cells
        l = ps.cell_lengths[cid]
        if l > 1 && l < best_size
            best_size = l
            best_cid  = cid
        end
    end
    @assert best_cid != 0 "No non-singleton base cell found"
    best_cid
end

# ─── solution checker ─────────────────────────────────────────────────────────

function _check_solution!(ss::SearchState, want_canonical::Bool)
    ds = ss.domain
    ps = ds.partition

    # Final EndTrace event
    tracer_add!(ds.tracer, TE_endtrace()) || return SolNone

    # Take rbase snapshot on first leaf
    if !ds_has_rbase(ds)
        ds_snapshot_rbase!(ds, ss.refiners)
    end

    @assert length(ps.base_cells) == ps.base_size

    sol = SolNone

    if tracing_symmetry(ds.tracer)
        perm = perm_between(ds.rbase_partition, ps)
        if rs_check_all(ss.refiners, perm)
            for r in ss.refiners.refiners
                solution_found!(r, perm)
            end
            sol = sols_add_solution!(ss.solutions, perm)
        end
    end

    if want_canonical && tracing_canonical(ds.tracer)
        sols_check_canonical!(ss.solutions, ds, ss.refiners)
    end

    sol
end

# ─── Build rbase ─────────────────────────────────────────────────────────────

function _build_rbase!(ss::SearchState)
    ps = ss.domain.partition
    ps.base_size == length(ps.base_cells) && begin
        ds_snapshot_rbase!(ss.domain, ss.refiners)
        return
    end

    cid  = _select_branching_cell(ss)
    cell = sort(collect(cell_values(ps, cid)))
    c    = cell[1]

    ds_push_rbase_branch_val!(ss.domain, c)
    ss_save_state!(ss)

    @assert ds_refine_cell_by!(ss.domain, cid, x -> (x == c)) "RBase build failure 1"

    ok = rs_do_refine!(ss.refiners, ss.domain, Left)
    @assert ok "RBase build failure 2"

    _build_rbase!(ss)

    ss_restore_state!(ss)
end

# ─── Simple group search ─────────────────────────────────────────────────────

function _group_search_recurse!(ss::SearchState, first_branch::Bool, depth::Int,
                                want_canonical::Bool)
    ps = ss.domain.partition
    base_domain_fixed(ps) && return _check_solution!(ss, want_canonical)

    cid = _select_branching_cell(ss)
    cell = first_branch ? sort(collect(cell_values(ps, cid))) :
                          collect(cell_values(ps, cid))

    doing_first = first_branch

    for c in cell
        if doing_first && first_branch
            ds_push_rbase_branch_val!(ss.domain, c)
        end
        side = (first_branch && doing_first) ? Left : Right

        @assert !(doing_first && !sols_orbit_needs_searching(ss.solutions, c, depth))

        skip = first_branch && !sols_orbit_needs_searching(ss.solutions, c, depth)
        if !skip
            ss_save_state!(ss)

            ok = ds_refine_cell_by!(ss.domain, cid, x -> (x == c))
            if ok
                ok2 = rs_do_refine!(ss.refiners, ss.domain, side)
                if ok2
                    ret = _group_search_recurse!(ss, doing_first, depth + 1,
                                                 want_canonical)
                    if !first_branch && ret != SolNone
                        ss_restore_state!(ss)
                        return ret
                    end
                end
            end

            ss_restore_state!(ss)

            if first_branch
                sols_set_orbit_searched!(ss.solutions, c, depth)
            end
        end

        doing_first = false
    end
    SolNone
end

"""Standard complete group search (stabilizer + generators)."""
function simple_group_search!(ss::SearchState; want_canonical::Bool = false)
    rs_init_refine!(ss.refiners, ss.domain, Left) || return
    _group_search_recurse!(ss, true, 0, want_canonical)
end

# ─── Coset search ─────────────────────────────────────────────────────────────

function _coset_search_recurse!(ss::SearchState, depth::Int, find_single::Bool)
    ps = ss.domain.partition
    base_domain_fixed(ps) && return _check_solution!(ss, false)

    cid  = _select_branching_cell(ss)
    cell = collect(cell_values(ps, cid))

    special_node = false

    for c in cell
        skip = special_node && !sols_orbit_needs_searching(ss.solutions, c, depth)
        if !skip
            ss_save_state!(ss)

            ok = ds_refine_cell_by!(ss.domain, cid, x -> (x == c))
            if ok
                ok2 = rs_do_refine!(ss.refiners, ss.domain, Right)
                if ok2
                    ret = _coset_search_recurse!(ss, depth + 1, find_single)
                    if ret == SolAfterFirst
                        if !special_node
                            ss_restore_state!(ss)
                            return ret
                        end
                    elseif ret == SolFirst
                        if find_single
                            ss_restore_state!(ss)
                            return ret
                        else
                            @assert !special_node
                            special_node = true
                        end
                    end
                end
            end

            ss_restore_state!(ss)

            if special_node
                sols_set_orbit_searched!(ss.solutions, c, depth)
            end
        end
    end

    special_node ? SolFirst : SolNone
end

"""Search for a single permutation (coset intersection)."""
function simple_coset_search!(ss::SearchState; find_single::Bool = true)
    # Build rbase first
    ss_save_state!(ss)
    rs_init_refine!(ss.refiners, ss.domain, Left) || begin
        ss_restore_state!(ss)
        return
    end
    _build_rbase!(ss)
    ss_restore_state!(ss)

    # Now do main search
    ss_save_state!(ss)
    ok = rs_init_refine!(ss.refiners, ss.domain, Right)
    if ok
        _coset_search_recurse!(ss, 0, find_single)
    end
    ss_restore_state!(ss)
end
