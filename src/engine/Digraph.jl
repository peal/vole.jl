# Digraph.jl — Edge-coloured directed graphs for Vole search.
# Port of rust/src/datastructures/digraph.rs
#
# Points are 1-indexed throughout.
# Edges are stored as Dict{Int, UInt64} (neighbour → colour).

# ─── hash constants ───────────────────────────────────────────────────────────

const _EDGE_OUT = UInt64(hash(1))
const _EDGE_IN  = UInt64(hash(2))

# ─── Digraph ──────────────────────────────────────────────────────────────────

struct Digraph
    n::Int                          # number of vertices
    edges::Vector{Dict{Int,UInt64}} # vertex → {neighbour → colour}
end

function Digraph(n::Int)
    Digraph(n, [Dict{Int,UInt64}() for _ in 1:n])
end

"""Build from adjacency list (1-indexed, simple directed edges)."""
function digraph_from_adj(adj::Vector{Vector{Int}})
    n = length(adj)
    dg = Digraph(n)
    for (i, nbrs) in enumerate(adj)
        for j in nbrs
            dg.edges[i][j] = get(dg.edges[i], j, UInt64(0)) + _EDGE_OUT
            dg.edges[j][i] = get(dg.edges[j], i, UInt64(0)) + _EDGE_IN
        end
    end
    dg
end

@inline digraph_neighbours(dg::Digraph, v::Int) = dg.edges[v]

"""Apply permutation to digraph: p maps vertex i to p(i)."""
function digraph_apply_perm(dg::Digraph, perm)
    n = dg.n
    new_edges = [Dict{Int,UInt64}() for _ in 1:n]
    for i in 1:n
        i_img = Int(GAP.gap_to_julia(GAP.Globals.OnPoints(i, perm)))
        for (target, colour) in dg.edges[i]
            new_edges[i_img][Int(GAP.gap_to_julia(GAP.Globals.OnPoints(target, perm)))] = colour
        end
    end
    Digraph(n, new_edges)
end

"""Merge `other` into `self` (in-place), using depth `d` for colour mixing."""
function digraph_merge!(self_edges::Vector{Dict{Int,UInt64}}, other::Digraph, d::Int)
    n_other = other.n
    depth_hash = UInt64(hash(d))
    while length(self_edges) < n_other
        push!(self_edges, Dict{Int,UInt64}())
    end
    for i in 1:n_other
        for (nbr, colour) in other.edges[i]
            mixed = UInt64(hash((colour, d)))
            self_edges[i][nbr] = get(self_edges[i], nbr, UInt64(0)) + mixed
        end
    end
end

function Base.:(==)(a::Digraph, b::Digraph)
    a.n == b.n && a.edges == b.edges
end

function Base.isless(a::Digraph, b::Digraph)
    a.n != b.n && return a.n < b.n
    for i in 1:a.n
        # Compare sorted edge lists for lexicographic order
        ea = sort!(collect(a.edges[i]))
        eb = sort!(collect(b.edges[i]))
        ea < eb && return true
        ea > eb && return false
    end
    false
end

# ─── DigraphStack (backtrackable accumulation of digraphs) ───────────────────

mutable struct DigraphStack
    n::Int
    edges::Vector{Dict{Int,UInt64}} # current merged adjacency
    depth::Int                      # number of graphs merged so far

    # Save/restore stacks
    edges_stack::Vector{Vector{Dict{Int,UInt64}}}
    depth_stack::Vector{Int}
end

function DigraphStack(n::Int)
    DigraphStack(n, [Dict{Int,UInt64}() for _ in 1:n], 0, [], Int[])
end

function dstack_digraph(ds::DigraphStack)
    Digraph(ds.n, ds.edges)
end

function dstack_digraph_at_depth(ds::DigraphStack, d::Int)
    # Return the merged digraph as it was at save-state depth d
    # (the edges saved at that depth)
    Digraph(ds.n, ds.edges_stack[d])
end

function dstack_add_graph!(ds::DigraphStack, dg::Digraph)
    digraph_merge!(ds.edges, dg, ds.depth)
    ds.depth += 1
end

function dstack_save_state!(ds::DigraphStack)
    # Deep-copy current edges
    saved = [copy(e) for e in ds.edges]
    push!(ds.edges_stack, saved)
    push!(ds.depth_stack, ds.depth)
end

function dstack_restore_state!(ds::DigraphStack)
    ds.edges = pop!(ds.edges_stack)
    ds.depth = pop!(ds.depth_stack)
end

state_depth(ds::DigraphStack) = length(ds.depth_stack)
