# StabTree.jl — Stabilizer trees for efficient orbit/stabilizer queries.
# Port of dependencies/BacktrackKit/gap/stabtree.g
#       and relevant parts of dependencies/BacktrackKit/gap/internal/util.g
#
# Delegates to GAP for group operations (Stabilizer, Orbits, GeneratorsOfGroup).
#
# A stabilizer tree represents the stabilizer chain for a group as a tree,
# enabling efficient repeated queries of the form:
#   - MinImage(G, tuple, OnTuples)
#   - Orbits(Stabilizer(G, tuple, OnTuples))
#   - Reduced orbital graphs of Stabilizer(G, tuple, OnTuples)
# by caching the chain and transversals at each level.

# ─── STNode ──────────────────────────────────────────────────────────────────

"""
Node in a stabilizer tree. Represents a (conjugate of a) point stabilizer.
`group` is the GAP group; `moved` is the set of non-fixed points;
`orbits` are the non-trivial orbits; `transversal` is a Schreier vector
mapping each orbit element to a perm bringing it one step toward the orbit min;
`children` maps orbit_min → stabilizer subtree.
"""
mutable struct STNode
    group::Any                              # GAP group (nothing for trivial)
    size::Int
    moved::Set{Int}
    orbits::Vector{Vector{Int}}             # non-trivial orbits, sorted
    orbitmin::Dict{Int,Int}                 # point → min of its orbit
    orbitminmap::Dict{Int,Vector{Int}}      # point → orbit
    transversal::Dict{Int,Any}             # Schreier vector: point → GAP perm
    children::Dict{Int,STNode}             # orbit_min → child STNode
    base::Vector{Int}                       # base prefix used to reach this node
    reduced_orbitals_cache::Dict{Int,Vector{Digraph}}  # n → reduced orbital graphs
end

function _st_trivial(base::Vector{Int})
    STNode(nothing, 1, Set{Int}(), Vector{Int}[], Dict{Int,Int}(),
           Dict{Int,Vector{Int}}(), Dict{Int,Any}(), Dict{Int,STNode}(),
           base, Dict{Int,Vector{Digraph}}())
end

function STNode(group::Any, size::Int, base::Vector{Int})
    node = STNode(group, size, Set{Int}(), Vector{Int}[], Dict{Int,Int}(),
                  Dict{Int,Vector{Int}}(), Dict{Int,Any}(), Dict{Int,STNode}(),
                  base, Dict{Int,Vector{Digraph}}())
    _st_build!(node)
    node
end

"""Build orbit structures and fill transversals for all non-trivial orbits."""
function _st_build!(node::STNode)
    gens = collect(GAP.Globals.GeneratorsOfGroup(node.group))
    for orb_gap in GAP.Globals.Orbits(node.group)
        orb = sort(Vector{Int}(GAP.gap_to_julia(orb_gap)))
        length(orb) == 1 && continue
        push!(node.orbits, orb)
        for pt in orb
            node.orbitmin[pt]    = orb[1]
            node.orbitminmap[pt] = orb
            push!(node.moved, pt)
        end
    end
    for orb in node.orbits
        _st_fill_transversal!(node, orb, copy(gens))
    end
end

# ─── Schreier transversal (port of _ST.fillTree) ─────────────────────────────

"""
BFS Schreier vector: `transversal[p]` = single-step GAP perm moving `p`
one step toward `orb[1]`. Applies the depth-limiting shortcut from stabtree.g.
"""
function _st_fill_transversal!(node::STNode, orb::Vector{Int}, gens::Vector)
    orbmin = orb[1]
    id     = GAP.Globals.One(node.group)
    node.transversal[orbmin] = id
    queue      = [orbmin]
    depthlist  = Dict{Int,Int}(orbmin => 0)
    i = 1
    while i <= length(queue)
        pt = queue[i]; i += 1
        for g in gens
            img = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(pt, g)))
            haskey(node.transversal, img) && continue
            # Depth-limiting shortcut (mirrors _ST.fillTree logic)
            if depthlist[pt] > 1 + floor(Int, log2(length(queue) + 1))
                full = _st_get_base_perm(node, pt)
                node.transversal[pt] = full
                depthlist[pt] = 0
                push!(gens, full)
            end
            depthlist[img] = depthlist[pt] + 1
            node.transversal[img] = GAP.Globals.Inverse(g)
            push!(queue, img)
        end
    end
end

"""
Follow the Schreier vector from `point` to the orbit minimum, building
the full perm. Memoizes the result in `transversal[point]`.
(Port of _ST.getBasePerm.)
"""
function _st_get_base_perm(node::STNode, point::Int)
    orbmin = node.orbitmin[point]
    point == orbmin && return node.transversal[orbmin]  # identity
    perm = node.transversal[point]
    img  = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(point, perm)))
    while img != orbmin
        perm = perm * node.transversal[img]
        img  = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(point, perm)))
    end
    node.transversal[point] = perm  # memoize
    perm
end

# ─── StabTree cache ───────────────────────────────────────────────────────────

"""Cache mapping GAP group identity → root STNode (uses object identity via IdDict)."""
const _STABTREE_CACHE = IdDict{Any,STNode}()

"""
    StabTree(group) → STNode

Return (and cache) the root stabilizer-tree node for `group`.
(Port of the GAP-level StabTree function.)
"""
function StabTree(group::Any)
    if !haskey(_STABTREE_CACHE, group)
        sz = Int(GAP.gap_to_julia(GAP.Globals.Size(group)))
        _STABTREE_CACHE[group] = sz == 1 ? _st_trivial(Int[]) :
                                            STNode(group, sz, Int[])
    end
    _STABTREE_CACHE[group]
end

# ─── MinImage descent (port of _ST.MinImage) ─────────────────────────────────

"""
    _st_min_image(tree, points, id) → NamedTuple

Compute the minimal image of `points` under the group represented by `tree`,
and return `(minimage, minperm, tree)` where:
- `minimage` is the lex-min image tuple,
- `minperm`  is the permutation mapping each `points[i]` to `minimage[i]`,
- `tree`     is the STNode for Stabilizer(G, minimage).

(Port of _ST.MinImage.)
"""
function _st_min_image(tree::STNode, points::Vector{Int}, id)
    perm    = id
    minlist = Int[]
    current = tree

    for pt in points
        p = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(pt, perm)))

        if !(p in current.moved)
            push!(minlist, p)
            continue
        end

        orbmin = current.orbitmin[p]
        push!(minlist, orbmin)

        # Ensure transversal filled for p's orbit (should already be from _st_build!)
        if !haskey(current.transversal, p)
            gens = collect(GAP.Globals.GeneratorsOfGroup(current.group))
            _st_fill_transversal!(current, current.orbitminmap[p], gens)
        end

        newperm = perm * _st_get_base_perm(current, p)

        # Build child node on demand
        if !haskey(current.children, orbmin)
            orb_size   = length(current.orbitminmap[orbmin])
            child_size = current.size ÷ orb_size
            if child_size <= 1
                current.children[orbmin] = _st_trivial([current.base; orbmin])
            else
                child_group = GAP.Globals.Stabilizer(current.group, orbmin)
                GAP.Globals.SetSize(child_group, child_size)
                current.children[orbmin] = STNode(child_group, child_size,
                                                   [current.base; orbmin])
            end
        end

        current = current.children[orbmin]
        perm    = newperm
    end

    (minimage = minlist, minperm = perm, tree = current)
end

# ─── Public stabilizer-tree interface ────────────────────────────────────────

"""
    stab_tree_stabilizer(group, points) → NamedTuple

(minimage, minperm, tree) for the minimal image of `points` under `group`.
(Port of StabTreeStabilizer.)
"""
function stab_tree_stabilizer(group::Any, points::Vector{Int})
    id = GAP.Globals.One(group)
    _st_min_image(StabTree(group), points, id)
end

"""
    stab_tree_stabilizer_orbits(group, points, n) → Vector{Vector{Int}}

Orbits of `Stabilizer(group, points, OnTuples)` on `[1..n]`, mapped back
to the original coordinates via the inverse of the min-image permutation.
Fixed points (singletons) are appended as `[x]`.
(Port of StabTreeStabilizerOrbits.)
"""
function stab_tree_stabilizer_orbits(group::Any, points::Vector{Int}, n::Int)
    ret = stab_tree_stabilizer(group, points)
    tree      = ret.tree
    inv_minp  = GAP.Globals.Inverse(ret.minperm)

    # Collect points already in non-trivial orbits
    in_orbs = Set{Int}()
    for o in tree.orbits
        union!(in_orbs, o)
    end

    # Add singleton orbits for fixed points in [1..n]
    singletons = [[x] for x in 1:n if x ∉ in_orbs]

    all_orbs = [tree.orbits; singletons]

    # Map back through minperm^-1
    [sort([Int(GAP.gap_to_julia(GAP.Globals.OnPoints(pt, inv_minp))) for pt in o])
     for o in all_orbs]
end

"""
    stab_tree_reduced_orbital_graphs(group, points, n) → Vector{Digraph}

Reduced orbital graphs of `Stabilizer(group, points, OnTuples)` on `[1..n]`,
mapped back to original coordinates.
(Port of StabTreeStabilizerReducedOrbitalGraphs.)
"""
function stab_tree_reduced_orbital_graphs(group::Any, points::Vector{Int}, n::Int)
    ret  = stab_tree_stabilizer(group, points)
    tree = ret.tree

    if !haskey(tree.reduced_orbitals_cache, n)
        graphs = isnothing(tree.group) ? Digraph[] :
                 _get_orbital_list_with_options(tree.group, n, true)
        tree.reduced_orbitals_cache[n] = graphs
    end

    inv_minp = GAP.Globals.Inverse(ret.minperm)
    [digraph_apply_perm(dg, inv_minp) for dg in tree.reduced_orbitals_cache[n]]
end

# ─── Orbital graph computation (port of _BTKit.getOrbitalListWithOptions) ────

"""
Fill representative elements: `reps[v]` is a GAP perm taking `orb[1]` to `v`.
(Port of _BTKit.fillRepElements.)
"""
function _fill_rep_elements(group, orb::Vector{Int})
    reps = Dict{Int,Any}()
    id   = GAP.Globals.One(group)
    reps[orb[1]] = id
    gens  = collect(GAP.Globals.GeneratorsOfGroup(group))
    queue = [orb[1]]
    i = 1
    while i <= length(queue)
        val = queue[i]; i += 1
        for g in gens
            img = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(val, g)))
            if !haskey(reps, img)
                reps[img] = reps[val] * g
                push!(queue, img)
            end
        end
    end
    reps
end

"""
    _get_orbital_list_with_options(group, n, skip_one_large) → Vector{Digraph}

Compute reduced orbital graphs for `group` acting on `[1..n]`.
When `skip_one_large = true`, the single largest orbital is omitted.
(Port of _BTKit.getOrbitalListWithOptions with maxval=n.)
"""
function _get_orbital_list_with_options(group, n::Int, skip_one_large::Bool)
    Int(GAP.gap_to_julia(GAP.Globals.Size(group))) == 1 && return Digraph[]

    lmp = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(group)))

    # All orbits of G on [1..n] (including singletons)
    orbits_gap = GAP.Globals.Orbits(group, GAP.GapObj(collect(1:n)), GAP.Globals.OnPoints)
    orbits = sort([sort(Vector{Int}(GAP.gap_to_julia(o))) for o in orbits_gap])

    # Per-point G-orbit size and index
    orbsizes = zeros(Int, n)
    orbpos   = zeros(Int, n)
    for (oi, orb) in enumerate(orbits)
        for pt in orb
            orbsizes[pt] = length(orb)
            orbpos[pt]   = oi
        end
    end

    # Inner orbits: for each G-orbit, orbits of Stab(G, orb[1]) on [1..lmp]
    innerorblist = [begin
        stab = GAP.Globals.Stabilizer(group, orb[1])
        inner_gap = GAP.Globals.Orbits(stab, GAP.GapObj(collect(1:lmp)),
                                        GAP.Globals.OnPoints)
        sort([sort(Vector{Int}(GAP.gap_to_julia(io))) for io in inner_gap])
    end for orb in orbits]

    # Total sizes (outer × inner) for skipOneLarge
    all_sizes = [length(orbits[oi]) * length(iorb)
                 for oi in eachindex(orbits)
                 for iorb in innerorblist[oi]]
    biggest = isempty(all_sizes) ? 0 : maximum(all_sizes)

    skipped_one_large = false
    graphlist = Digraph[]

    for (oi, orb) in enumerate(orbits)
        orbreps = Dict{Int,Any}()   # filled lazily

        for iorb in innerorblist[oi]
            total    = length(orb) * length(iorb)
            iorb1    = iorb[1]

            # skipOneLarge: omit the single largest orbital
            if total == biggest && skip_one_large && !skipped_one_large
                skipped_one_large = true
                continue
            end

            # Skip if iorb has the same size as the G-orbit of iorb[1]
            # (stabilizer doesn't refine this G-orbit)
            iorb1_outer = iorb1 <= n ? orbsizes[iorb1] : length(iorb)
            length(iorb) == iorb1_outer && continue

            # Skip if in same G-orbit and stabilizer orbit misses exactly one point
            iorb1_outer_pos = iorb1 <= n ? orbpos[iorb1] : -1
            if orbpos[orb[1]] == iorb1_outer_pos &&
               length(iorb) + 1 == iorb1_outer
                continue
            end

            # Skip trivial self-orbit (base point fixed by itself)
            orb[1] == iorb1 && length(iorb) == 1 && continue

            # Build adjacency: v → images of iorb under the rep for v
            if isempty(orbreps)
                orbreps = _fill_rep_elements(group, orb)
            end
            adj = [Int[] for _ in 1:n]
            for v in orb
                v > n && continue
                rep = orbreps[v]
                for j in iorb
                    img = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(j, rep)))
                    img <= n && push!(adj[v], img)
                end
            end
            push!(graphlist, digraph_from_adj(adj))
        end
    end

    graphlist
end
