# Vole.jl: Refiner types and constraint-to-refiner conversion
# Ported from gap/refiners.gi

using GAP

"""
    _VoleRefiner

Internal representation of a Vole refiner with its JSON encoding.
Fields:
- `con`: Dict to serialize as JSON constraint for Rust
- `largest_required_point`: minimum n such that search must include [1..n]
- `largest_moved_point`: maximum n (or nothing for infinity)
- `is_group_constraint`: whether this represents a group (vs coset)
"""
struct _VoleRefiner
    con::Dict{String, Any}
    largest_required_point::Int
    largest_moved_point::Union{Int, Nothing}
    is_group_constraint::Bool
end

"""
    VoleRefiner

Namespace for Vole refiner constructors, mirroring the GAP `VoleRefiner` record.
"""
module VoleRefiner

using ..Vole: _VoleRefiner, GAP

"""
    in_symmetric_group(s) -> _VoleRefiner

Refiner for `Sym(s)` where `s` is a vector of positive integers or a positive integer k
(interpreted as [1..k]).
"""
function in_symmetric_group(s::AbstractVector{Int})
    pts = sort(s)
    lrp = isempty(pts) ? 0 : maximum(pts)
    _VoleRefiner(
        Dict("InSymmetricGroup" => Dict("points" => pts)),
        lrp,
        lrp,
        true,
    )
end
function in_symmetric_group(k::Int)
    pts = collect(1:k)
    _VoleRefiner(
        Dict("InSymmetricGroup" => Dict("points" => pts)),
        k,
        k,
        true,
    )
end
InSymmetricGroup = in_symmetric_group

# --- Stabilizers ---

"""
    set_stabilizer(s::AbstractVector{Int}) -> _VoleRefiner

Refiner for the stabilizer of set `s` under `OnSets`.
"""
function set_stabilizer(s::AbstractVector{Int})
    pts = sort(s)
    lrp = isempty(pts) ? 0 : maximum(pts)
    _VoleRefiner(
        Dict("SetStab" => Dict("points" => pts)),
        lrp,
        nothing,
        true,
    )
end
SetStab = set_stabilizer

"""
    tuple_stabilizer(s::AbstractVector{Int}) -> _VoleRefiner

Refiner for the stabilizer of tuple `s` under `OnTuples`.
"""
function tuple_stabilizer(s::AbstractVector{Int})
    lrp = isempty(s) ? 0 : maximum(s)
    _VoleRefiner(
        Dict("TupleStab" => Dict("points" => s)),
        lrp,
        nothing,
        true,
    )
end
TupleStab = tuple_stabilizer

"""
    set_set_stabilizer(s) -> _VoleRefiner

Refiner for the stabilizer of a set of sets `s` under `OnSetsSets`.
"""
function set_set_stabilizer(s::AbstractVector)
    flat = [x for inner in s for x in inner]
    lrp = isempty(flat) ? 0 : maximum(flat)
    _VoleRefiner(
        Dict("SetSetStab" => Dict("points" => [sort(inner) for inner in s])),
        lrp,
        nothing,
        true,
    )
end
SetSetStab = set_set_stabilizer

"""
    set_tuple_stabilizer(s) -> _VoleRefiner

Refiner for the stabilizer of a set of tuples `s` under `OnSetsTuples`.
"""
function set_tuple_stabilizer(s::AbstractVector)
    flat = [x for inner in s for x in inner]
    lrp = isempty(flat) ? 0 : maximum(flat)
    _VoleRefiner(
        Dict("SetTupleStab" => Dict("points" => collect(s))),
        lrp,
        nothing,
        true,
    )
end
SetTupleStab = set_tuple_stabilizer

"""
    digraph_stabilizer(edges) -> _VoleRefiner

Refiner for the stabilizer of a digraph under `OnDigraphs`.
`edges` is a vector of adjacency lists (1-indexed), or a GAP Digraph object.
"""
function digraph_stabilizer(edges::AbstractVector)
    flat = [x for inner in edges for x in inner]
    lrp = max(length(edges), isempty(flat) ? 0 : maximum(flat))
    _VoleRefiner(
        Dict("DigraphStab" => Dict("edges" => [collect(inner) for inner in edges])),
        lrp,
        nothing,
        true,
    )
end
function digraph_stabilizer(D::GAP.GapObj)
    edges = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(D)]
    digraph_stabilizer(edges)
end
DigraphStab = digraph_stabilizer

# --- Transporters ---

"""
    set_transporter(s::AbstractVector{Int}, t::AbstractVector{Int}) -> _VoleRefiner

Refiner for the transporter of set `s` to set `t` under `OnSets`.
"""
function set_transporter(s::AbstractVector{Int}, t::AbstractVector{Int})
    lrp = max(isempty(s) ? 0 : maximum(s), isempty(t) ? 0 : maximum(t))
    _VoleRefiner(
        Dict("SetTransport" => Dict("left_points" => sort(s), "right_points" => sort(t))),
        lrp,
        nothing,
        false,
    )
end
SetTransporter = set_transporter

"""
    tuple_transporter(s::AbstractVector{Int}, t::AbstractVector{Int}) -> _VoleRefiner

Refiner for the transporter of tuple `s` to tuple `t` under `OnTuples`.
"""
function tuple_transporter(s::AbstractVector{Int}, t::AbstractVector{Int})
    lrp = max(isempty(s) ? 0 : maximum(s), isempty(t) ? 0 : maximum(t))
    _VoleRefiner(
        Dict("TupleTransport" => Dict("left_points" => s, "right_points" => t)),
        lrp,
        nothing,
        false,
    )
end
TupleTransporter = tuple_transporter

"""
    set_set_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of set-of-sets `s` to `t` under `OnSetsSets`.
"""
function set_set_transporter(s::AbstractVector, t::AbstractVector)
    flat_s = [x for inner in s for x in inner]
    flat_t = [x for inner in t for x in inner]
    lrp = max(isempty(flat_s) ? 0 : maximum(flat_s), isempty(flat_t) ? 0 : maximum(flat_t))
    _VoleRefiner(
        Dict("SetSetTransport" => Dict(
            "left_points"  => [sort(inner) for inner in s],
            "right_points" => [sort(inner) for inner in t],
        )),
        lrp,
        nothing,
        false,
    )
end
SetSetTransporter = set_set_transporter

"""
    set_tuple_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of set-of-tuples `s` to `t` under `OnSetsTuples`.
"""
function set_tuple_transporter(s::AbstractVector, t::AbstractVector)
    flat_s = [x for inner in s for x in inner]
    flat_t = [x for inner in t for x in inner]
    lrp = max(isempty(flat_s) ? 0 : maximum(flat_s), isempty(flat_t) ? 0 : maximum(flat_t))
    _VoleRefiner(
        Dict("SetTupleTransport" => Dict(
            "left_points"  => collect(s),
            "right_points" => collect(t),
        )),
        lrp,
        nothing,
        false,
    )
end
SetTupleTransporter = set_tuple_transporter

"""
    digraph_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of digraph `s` to `t` under `OnDigraphs`.
`s` and `t` are vectors of adjacency lists (1-indexed) or GAP Digraph objects.
"""
function digraph_transporter(s::AbstractVector, t::AbstractVector)
    flat_s = [x for inner in s for x in inner]
    flat_t = [x for inner in t for x in inner]
    lrp = max(
        max(length(s), isempty(flat_s) ? 0 : maximum(flat_s)),
        max(length(t), isempty(flat_t) ? 0 : maximum(flat_t)),
    )
    _VoleRefiner(
        Dict("DigraphTransport" => Dict(
            "left_edges"  => [collect(inner) for inner in s],
            "right_edges" => [collect(inner) for inner in t],
        )),
        lrp,
        nothing,
        false,
    )
end
function digraph_transporter(s::GAP.GapObj, t::GAP.GapObj)
    s_edges = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(s)]
    t_edges = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(t)]
    digraph_transporter(s_edges, t_edges)
end
DigraphTransporter = digraph_transporter

end # module VoleRefiner

# --- Constraint to Refiner conversion ---

"""
    _constraint_to_refiners(con::_VoleConstraint) -> Vector{_VoleRefiner}

Convert a high-level constraint to a list of Vole refiners.
Ported from VoleRefiner.FromConstraint in gap/refiners.gi.
"""
function _constraint_to_refiners(con::_VoleConstraint)
    kind = con.kind
    src = con.source
    res = con.result
    act = con.action

    if kind == :none
        # No constraint: nothing refiner (always fails)
        # We signal this via is_known_empty, but create a TupleStab([])
        # that the Rust engine treats as trivial
        return [VoleRefiner.tuple_stabilizer(Int[])]

    elseif kind == :moved_points
        return [VoleRefiner.in_symmetric_group(src)]

    elseif kind == :largest_moved_point
        return [VoleRefiner.in_symmetric_group(src)]

    elseif kind == :in_group
        G = src
        if GAP.Globals.IsNaturalSymmetricGroup(G)
            pts = [Int(x) for x in GAP.Globals.MovedPoints(G)]
            return [VoleRefiner.in_symmetric_group(pts)]
        else
            return [_in_group_refiner(G)]
        end

    elseif kind == :in_coset
        C = src
        G = GAP.Globals.ActingDomain(C)
        rep = GAP.Globals.Representative(C)
        return [_in_coset_refiner_from_group_rep(G, rep)]

    elseif kind == :normalize
        H = src
        return [_normalize_refiner(H)]

    elseif kind == :centralize
        x = src
        if GAP.Globals.IsPerm(x)
            G = GAP.Globals.Group(x)
        else
            G = x  # Already a group
        end
        return [_normalize_refiner(G)]

    elseif kind == :is_even
        return [_is_even_refiner()]

    elseif kind == :is_odd
        return [_is_odd_refiner()]

    elseif kind == :stabilize
        return _stabilize_to_refiners(src, act)

    elseif kind == :transport
        return _transport_to_refiners(src, res, act)

    else
        error("Unknown constraint kind: $kind")
    end
end

function _stabilize_to_refiners(src, act::Symbol)
    if act == :on_points
        if src isa Integer
            return [VoleRefiner.tuple_stabilizer([Int(src)])]
        else
            error("OnPoints stabilizer requires integer source, got $(typeof(src))")
        end
    elseif act == :on_tuples
        if src isa AbstractVector{Int} || (src isa AbstractVector && all(x -> x isa Integer, src))
            return [VoleRefiner.tuple_stabilizer([Int(x) for x in src])]
        else
            error("OnTuples stabilizer requires vector of integers, got $(typeof(src))")
        end
    elseif act == :on_sets
        if src isa AbstractVector
            return [VoleRefiner.set_stabilizer([Int(x) for x in src])]
        else
            error("OnSets stabilizer requires vector, got $(typeof(src))")
        end
    elseif act == :on_sets_sets
        return [VoleRefiner.set_set_stabilizer([[Int(x) for x in inner] for inner in src])]
    elseif act == :on_sets_tuples
        return [VoleRefiner.set_tuple_stabilizer([[Int(x) for x in inner] for inner in src])]
    elseif act == :on_digraphs
        if src isa GAP.GapObj && GAP.Globals.IsDigraph(src)
            return [VoleRefiner.digraph_stabilizer(src)]
        elseif src isa AbstractVector
            return [VoleRefiner.digraph_stabilizer([[Int(x) for x in inner] for inner in src])]
        else
            error("OnDigraphs stabilizer requires digraph or adjacency list, got $(typeof(src))")
        end
    elseif act == :on_tuples_digraphs
        # Stabilize a list of digraphs
        if src isa AbstractVector
            return [VoleRefiner.digraph_stabilizer(d) for d in src]
        else
            error("OnTuplesDigraphs stabilizer requires vector of digraphs")
        end
    elseif act == :on_tuples_tuples
        return [VoleRefiner.tuple_stabilizer([Int(x) for x in inner]) for inner in src]
    elseif act == :on_tuples_sets
        return [VoleRefiner.set_stabilizer([Int(x) for x in inner]) for inner in src]
    else
        error("Unsupported action: $act")
    end
end

function _transport_to_refiners(src, res, act::Symbol)
    if act == :on_points
        if src isa Integer
            return [VoleRefiner.tuple_transporter([Int(src)], [Int(res)])]
        else
            error("OnPoints transporter requires integer arguments")
        end
    elseif act == :on_tuples
        s = [Int(x) for x in src]
        t = [Int(x) for x in res]
        return [VoleRefiner.tuple_transporter(s, t)]
    elseif act == :on_sets
        s = sort([Int(x) for x in src])
        t = sort([Int(x) for x in res])
        return [VoleRefiner.set_transporter(s, t)]
    elseif act == :on_sets_sets
        s = [[Int(x) for x in inner] for inner in src]
        t = [[Int(x) for x in inner] for inner in res]
        return [VoleRefiner.set_set_transporter(s, t)]
    elseif act == :on_sets_tuples
        s = [[Int(x) for x in inner] for inner in src]
        t = [[Int(x) for x in inner] for inner in res]
        return [VoleRefiner.set_tuple_transporter(s, t)]
    elseif act == :on_digraphs
        if src isa GAP.GapObj && GAP.Globals.IsDigraph(src)
            return [VoleRefiner.digraph_transporter(src, res)]
        elseif src isa AbstractVector
            s = [[Int(x) for x in inner] for inner in src]
            t = [[Int(x) for x in inner] for inner in res]
            return [VoleRefiner.digraph_transporter(s, t)]
        else
            error("OnDigraphs transporter requires digraph arguments")
        end
    elseif act == :on_tuples_digraphs
        return [VoleRefiner.digraph_transporter(s, t) for (s, t) in zip(src, res)]
    elseif act == :on_tuples_tuples
        return [VoleRefiner.tuple_transporter([Int(x) for x in s], [Int(x) for x in t])
                for (s, t) in zip(src, res)]
    elseif act == :on_tuples_sets
        return [VoleRefiner.set_transporter([Int(x) for x in s], [Int(x) for x in t])
                for (s, t) in zip(src, res)]
    else
        error("Unsupported action: $act")
    end
end

"""
    _in_group_refiner(G::GAP.GapObj) -> _VoleRefiner

Create a VoleRefiner for the constraint that permutations lie in group G.
For symmetric groups, uses InSymmetricGroup. Otherwise uses a GAP-based refiner
stored as a GapRefiner placeholder (to be resolved at call time).
"""
function _in_group_refiner(G::GAP.GapObj)
    if GAP.Globals.IsNaturalSymmetricGroup(G)
        pts = sort([Int(x) for x in GAP.Globals.MovedPoints(G)])
        return VoleRefiner.in_symmetric_group(pts)
    else
        lmp = Int(GAP.Globals.LargestMovedPoint(G))
        # Use GB_Con.InGroupSimple equivalent - this requires a GAP callback
        # Store a marker that will be resolved in comms.jl
        return _VoleRefiner(
            Dict("GapRefiner" => Dict("gap_id" => 0)),  # 0 = placeholder
            lmp,
            lmp,
            true,
            # We'll store the actual GAP group for callback resolution
        ) |> r -> _GapGroupRefiner(G, r)
    end
end

"""
    _GapGroupRefiner

A refiner that requires a GAP callback to evaluate.
"""
struct _GapGroupRefiner
    gap_group::GAP.GapObj
    refiner_base::_VoleRefiner
end

function _in_coset_refiner(C::GAP.GapObj)
    G = GAP.Globals.ActingDomain(C)
    rep = GAP.Globals.Representative(C)
    return _in_coset_refiner_from_group_rep(G, rep)
end

function _in_coset_refiner_from_group_rep(G::GAP.GapObj, rep::GAP.GapObj)
    lmp = Int(GAP.Globals.LargestMovedPoint(GAP.GapObj([G, rep])))
    return _GapGroupRefiner(G, _VoleRefiner(
        Dict("GapRefiner" => Dict("gap_id" => 0)),
        lmp, lmp, false,
    ))
end

function _normalize_refiner(H::GAP.GapObj)
    lmp = Int(GAP.Globals.LargestMovedPoint(H))
    return _GapGroupRefiner(H, _VoleRefiner(
        Dict("GapRefiner" => Dict("gap_id" => 0)),
        lmp, lmp, true,
    ))
end

function _is_even_refiner()
    # Even permutations: use a GAP refiner
    # For now, create a placeholder; in v1 we rely on GAP.jl callback
    _VoleRefiner(
        Dict("GapRefiner" => Dict("gap_id" => 0)),
        0, nothing, true,
    )
end

function _is_odd_refiner()
    _VoleRefiner(
        Dict("GapRefiner" => Dict("gap_id" => 0)),
        0, nothing, false,
    )
end
