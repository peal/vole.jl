# Solutions.jl — Collect search solutions, orbit pruning, canonical image.
# Port of rust/src/vole/solutions.rs and rust/src/datastructures/unionfind.rs

# ─── UnionFind ───────────────────────────────────────────────────────────────

"""
Union-Find with a per-orbit 'depth_explored' field for orbit pruning.
Points are 1-indexed.
"""
mutable struct UnionFind
    n::Int
    orbit_mins::Vector{Int}    # parent pointer; typemax(Int) means root
    depth_explored::Vector{Int}
end

function UnionFind(n::Int)
    UnionFind(n, fill(typemax(Int), n), fill(typemax(Int), n))
end

function uf_find(uf::UnionFind, p::Int)
    while uf.orbit_mins[p] != typemax(Int)
        p = uf.orbit_mins[p]
    end
    p
end

function uf_union!(uf::UnionFind, a::Int, b::Int)
    a == b && return false
    af = uf_find(uf, a)
    bf = uf_find(uf, b)
    af == bf && return false

    min_depth = min(uf.depth_explored[af], uf.depth_explored[bf])
    base = min(af, bf)

    uf.orbit_mins[af] = base
    uf.orbit_mins[bf] = base
    uf.orbit_mins[a]  = base
    uf.orbit_mins[b]  = base
    uf.orbit_mins[base] = typemax(Int)
    uf.depth_explored[base] = min_depth
    true
end

function uf_union_perm!(uf::UnionFind, perm)
    for i in 1:uf.n
        uf_union!(uf, i, _apply_perm(perm, i))
    end
end

function uf_orbit_needs_searching(uf::UnionFind, c::Int, depth::Int)
    c > uf.n && return true
    uf.orbit_mins[c] != typemax(Int) && return false  # not a root
    uf.depth_explored[c] > depth
end

function uf_set_orbit_searched!(uf::UnionFind, c::Int, depth::Int)
    c > uf.n && return
    cf = uf_find(uf, c)
    uf.depth_explored[cf] = depth
end

function uf_to_orbits(uf::UnionFind)
    orbits = Dict{Int, Vector{Int}}()
    for i in 1:uf.n
        root = uf_find(uf, i)
        push!(get!(orbits, root, Int[]), i)
    end
    orbs = collect(values(orbits))
    for o in orbs; sort!(o); end
    sort!(orbs)
    orbs
end

# ─── Canonical state ─────────────────────────────────────────────────────────

mutable struct CanonicalState
    trace_version::Int
    perm::Any        # GAP permutation
    images::Any      # Vector of refiner images
end

# ─── Solutions ───────────────────────────────────────────────────────────────

mutable struct Solutions
    first_sol_inv::Any            # GAP permutation or nothing
    sols::Vector{Any}             # list of solution GAP permutations
    orbits::UnionFind
    canonical::Union{CanonicalState, Nothing}
end

function Solutions(n::Int)
    Solutions(nothing, Any[], UnionFind(n), nothing)
end

@enum SolutionFound SolNone SolFirst SolAfterFirst

function sols_add_solution!(sols::Solutions, perm)
    if sols.first_sol_inv === nothing
        sols.first_sol_inv = GAP.Globals.Inverse(perm)
    end

    p_coset = sols.first_sol_inv * perm
    push!(sols.sols, perm)
    uf_union_perm!(sols.orbits, p_coset)

    length(sols.sols) == 1 ? SolFirst : SolAfterFirst
end

function sols_orbit_needs_searching(sols::Solutions, c::Int, depth::Int)
    sols.first_sol_inv === nothing && return true
    # Map c through first_sol_inv to get the "canonical" representative
    c_mapped = _apply_perm(sols.first_sol_inv, c)
    uf_orbit_needs_searching(sols.orbits, c_mapped, depth)
end

function sols_set_orbit_searched!(sols::Solutions, c::Int, depth::Int)
    sols.first_sol_inv === nothing && return
    c_mapped = _apply_perm(sols.first_sol_inv, c)
    uf_set_orbit_searched!(sols.orbits, c_mapped, depth)
end

# ─── Canonical image computation ─────────────────────────────────────────────

"""
Update the canonical image if the current partition gives a better one.
`rs` is the RefinerStore for computing images.
"""
function sols_check_canonical!(sols::Solutions, ds::DomainState, rs)
    ps = ds.partition
    n  = ps.base_size

    rbase = ds.rbase_partition
    rbase === nothing && return  # no rbase yet

    # Compute canonical perm via MinimalImage(G, preimage, OnTuples):
    # perm maps preimage[i] → postimage[i] where postimage is the G-min image.
    preimage = collect(ps.base_fixed_values)
    G = rs_canonical_group(rs)
    postimage = if G !== nothing
        stab_tree_stabilizer(G, preimage).minimage
    else
        collect(1:n)  # Sym(n): lex-min image is always [1..n]
    end
    perm_vec = collect(1:n)
    for i in 1:n
        perm_vec[preimage[i]] = postimage[i]
    end
    perm = GAP.Globals.PermList(GAP.GapObj(perm_vec))

    # Clear canonical if we found a better trace
    if sols.canonical !== nothing
        if sols.canonical.trace_version < ds.tracer.canonical_version
            sols.canonical = nothing
        end
    end

    if sols.canonical === nothing
        images = rs_canonical_images(rs, perm)
        sols.canonical = CanonicalState(ds.tracer.canonical_version, perm, images)
    else
        better = rs_smaller_canonical_image(rs, perm, sols.canonical.images)
        if better !== nothing
            sols.canonical = CanonicalState(
                ds.tracer.canonical_version, perm, better
            )
        end
    end
end

# ─── Perm helpers ─────────────────────────────────────────────────────────────

"""Inverse of a GAP permutation."""
_inv_perm_safe(perm) = GAP.Globals.Inverse(perm)
