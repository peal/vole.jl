# Vole.jl: Refiner constructors and constraint-to-refiner conversion
# Ported from gap/refiners.gi

"""
    VoleRefiner

Namespace for Vole refiner constructors. Refiners are lower-level than
constraints and map directly to Rust engine primitives via JSON.
"""
module VoleRefiner

using GAP
using ..: _VoleRefiner, _GapGroupRefiner, _AnyRefiner, Constraint

# Helper: largest element of an integer collection (0 if empty)
_max_pt(s) = isempty(s) ? 0 : maximum(Int(x) for x in s)
_flat_max(s) = isempty(s) ? 0 : _max_pt(x for inner in s for x in inner)

# =========================================================================
# In-group refiner
# =========================================================================

"""
    in_symmetric_group(s) -> _VoleRefiner

Refiner for `Sym(s)` where `s` is a set of positive integers or an integer `k`
(interpreted as `[1..k]`).
"""
function in_symmetric_group(s::AbstractVector{<:Integer})
    pts = sort(Int.(s))
    lrp = _max_pt(pts)
    _VoleRefiner(Dict{String,Any}("InSymmetricGroup" => Dict{String,Any}("points" => pts)),
                 lrp, lrp, true)
end
function in_symmetric_group(k::Integer)
    pts = collect(1:Int(k))
    _VoleRefiner(Dict{String,Any}("InSymmetricGroup" => Dict{String,Any}("points" => pts)),
                 Int(k), Int(k), true)
end
InSymmetricGroup = in_symmetric_group

# =========================================================================
# Stabilizer refiners
# =========================================================================

"""
    set_stab(s::AbstractVector{Int}) -> _VoleRefiner

Refiner for the pointwise stabilizer of set `s` under OnSets.
"""
function set_stab(s::AbstractVector{<:Integer})
    pts = sort(Int.(s))
    lrp = _max_pt(pts)
    _VoleRefiner(Dict{String,Any}("SetStab" => Dict{String,Any}("points" => pts)),
                 lrp, nothing, true)
end
SetStab = set_stab

"""
    tuple_stab(s::AbstractVector{Int}) -> _VoleRefiner

Refiner for the stabilizer of tuple `s` under OnTuples.
"""
function tuple_stab(s::AbstractVector{<:Integer})
    pts = Int.(s)
    lrp = _max_pt(pts)
    _VoleRefiner(Dict{String,Any}("TupleStab" => Dict{String,Any}("points" => pts)),
                 lrp, nothing, true)
end
TupleStab = tuple_stab

"""
    set_set_stab(s) -> _VoleRefiner

Refiner for the stabilizer of a set-of-sets `s` under OnSetsSets.
"""
function set_set_stab(s::AbstractVector)
    pts = [sort(Int.(inner)) for inner in s]
    lrp = _flat_max(pts)
    _VoleRefiner(Dict{String,Any}("SetSetStab" => Dict{String,Any}("points" => pts)),
                 lrp, nothing, true)
end
SetSetStab = set_set_stab

"""
    set_tuple_stab(s) -> _VoleRefiner

Refiner for the stabilizer of a set-of-tuples `s` under OnSetsTuples.
"""
function set_tuple_stab(s::AbstractVector)
    pts = [Int.(inner) for inner in s]
    lrp = _flat_max(pts)
    _VoleRefiner(Dict{String,Any}("SetTupleStab" => Dict{String,Any}("points" => pts)),
                 lrp, nothing, true)
end
SetTupleStab = set_tuple_stab

"""
    digraph_stab(edges) -> _VoleRefiner

Refiner for the stabilizer of a digraph under OnDigraphs.
`edges` is a vector of adjacency lists (1-indexed).
"""
function digraph_stab(edges::AbstractVector)
    adj = [Int.(inner) for inner in edges]
    flat = [x for inner in adj for x in inner]
    lrp = max(length(adj), _max_pt(flat))
    _VoleRefiner(Dict{String,Any}("DigraphStab" => Dict{String,Any}("edges" => adj)),
                 lrp, nothing, true)
end
function digraph_stab(D::GAP.GapObj)
    adj = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(D)]
    digraph_stab(adj)
end
DigraphStab = digraph_stab

# =========================================================================
# Transporter refiners
# =========================================================================

"""
    set_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of set `s` to set `t` under OnSets.
"""
function set_transporter(s::AbstractVector{<:Integer}, t::AbstractVector{<:Integer})
    lrp = max(_max_pt(s), _max_pt(t))
    _VoleRefiner(Dict{String,Any}("SetTransport" => Dict{String,Any}(
                     "left_points" => sort(Int.(s)), "right_points" => sort(Int.(t)))),
                 lrp, nothing, false)
end
SetTransporter = set_transporter

"""
    tuple_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of tuple `s` to tuple `t` under OnTuples.
"""
function tuple_transporter(s::AbstractVector{<:Integer}, t::AbstractVector{<:Integer})
    lrp = max(_max_pt(s), _max_pt(t))
    _VoleRefiner(Dict{String,Any}("TupleTransport" => Dict{String,Any}(
                     "left_points" => Int.(s), "right_points" => Int.(t))),
                 lrp, nothing, false)
end
TupleTransporter = tuple_transporter

"""
    set_set_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of set-of-sets `s` to `t` under OnSetsSets.
"""
function set_set_transporter(s::AbstractVector, t::AbstractVector)
    sp = [sort(Int.(inner)) for inner in s]
    tp = [sort(Int.(inner)) for inner in t]
    lrp = max(_flat_max(sp), _flat_max(tp))
    _VoleRefiner(Dict{String,Any}("SetSetTransport" => Dict{String,Any}(
                     "left_points" => sp, "right_points" => tp)),
                 lrp, nothing, false)
end
SetSetTransporter = set_set_transporter

"""
    set_tuple_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of set-of-tuples `s` to `t` under OnSetsTuples.
"""
function set_tuple_transporter(s::AbstractVector, t::AbstractVector)
    sp = [Int.(inner) for inner in s]
    tp = [Int.(inner) for inner in t]
    lrp = max(_flat_max(sp), _flat_max(tp))
    _VoleRefiner(Dict{String,Any}("SetTupleTransport" => Dict{String,Any}(
                     "left_points" => sp, "right_points" => tp)),
                 lrp, nothing, false)
end
SetTupleTransporter = set_tuple_transporter

"""
    digraph_transporter(s, t) -> _VoleRefiner

Refiner for the transporter of digraph `s` to `t` under OnDigraphs.
`s` and `t` are adjacency lists (1-indexed) or GAP Digraph objects.
"""
function digraph_transporter(s::AbstractVector, t::AbstractVector)
    sa = [Int.(inner) for inner in s]
    ta = [Int.(inner) for inner in t]
    flat_s = [x for inner in sa for x in inner]
    flat_t = [x for inner in ta for x in inner]
    lrp = max(max(length(sa), _max_pt(flat_s)), max(length(ta), _max_pt(flat_t)))
    _VoleRefiner(Dict{String,Any}("DigraphTransport" => Dict{String,Any}(
                     "left_edges" => sa, "right_edges" => ta)),
                 lrp, nothing, false)
end
function digraph_transporter(s::GAP.GapObj, t::GAP.GapObj)
    sa = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(s)]
    ta = [[Int(x) for x in row] for row in GAP.Globals.OutNeighbours(t)]
    digraph_transporter(sa, ta)
end
DigraphTransporter = digraph_transporter

# =========================================================================
# Constraint → Refiner conversion
# Ported from VoleRefiner.FromConstraint in gap/refiners.gi
# =========================================================================

"""
    from_constraint(con::Constraint.VoleConstraint) -> Vector{_AnyRefiner}

Convert a high-level constraint to a list of Vole refiners suitable for
passing to the Rust engine.
"""
function from_constraint(con::Constraint.VoleConstraint)
    kind = con.kind
    src  = con.source
    res  = con.result
    act  = con.action

    if kind == :none
        # Empty constraint: use a trivially-satisfiable refiner with no effect
        return _AnyRefiner[tuple_stab(Int[])]

    elseif kind == :moved_points
        return _AnyRefiner[in_symmetric_group(Vector{Int}(src))]

    elseif kind == :largest_moved_point
        return _AnyRefiner[in_symmetric_group(Int(src))]

    elseif kind == :in_group
        G = src
        if Bool(GAP.Globals.IsNaturalSymmetricGroup(G))
            pts = sort([Int(x) for x in GAP.Globals.MovedPoints(G)])
            return _AnyRefiner[in_symmetric_group(pts)]
        else
            lmp = Int(GAP.Globals.LargestMovedPoint(G))
            gap_id_placeholder = 0  # resolved at call time
            r = _GapGroupRefiner(G,
                Dict{String,Any}("GapRefiner" => Dict{String,Any}("gap_id" => gap_id_placeholder)),
                lmp, lmp, true)
            return _AnyRefiner[r]
        end

    elseif kind == :in_coset
        C = src
        G = GAP.Globals.ActingDomain(C)
        rep = GAP.Globals.Representative(C)
        lmp = Int(GAP.Globals.LargestMovedPoint(GAP.GapObj([G, rep])))
        r = _GapGroupRefiner((G, rep),
            Dict{String,Any}("GapRefiner" => Dict{String,Any}("gap_id" => 0)),
            lmp, lmp, false)
        return _AnyRefiner[r]

    elseif kind == :normalize
        H = src
        lmp = Int(GAP.Globals.LargestMovedPoint(H))
        r = _GapGroupRefiner((:normalizer, H),
            Dict{String,Any}("GapRefiner" => Dict{String,Any}("gap_id" => 0)),
            lmp, lmp, true)
        return _AnyRefiner[r]

    elseif kind == :centralize
        x = src
        H = if Bool(GAP.Globals.IsPerm(x)); GAP.Globals.Group(x) else x end
        lmp = Int(GAP.Globals.LargestMovedPoint(H))
        r = _GapGroupRefiner((:centralizer, H),
            Dict{String,Any}("GapRefiner" => Dict{String,Any}("gap_id" => 0)),
            lmp, lmp, true)
        return _AnyRefiner[r]

    elseif kind == :is_even
        r = _GapGroupRefiner(:is_even,
            Dict{String,Any}("GapRefiner" => Dict{String,Any}("gap_id" => 0)),
            0, nothing, true)
        return _AnyRefiner[r]

    elseif kind == :is_odd
        r = _GapGroupRefiner(:is_odd,
            Dict{String,Any}("GapRefiner" => Dict{String,Any}("gap_id" => 0)),
            0, nothing, false)
        return _AnyRefiner[r]

    elseif kind == :stabilize
        return _stabilize_to_refiners(src, act)

    elseif kind == :transport
        return _transport_to_refiners(src, res, act)

    else
        error("Unknown constraint kind: $kind")
    end
end

function _stabilize_to_refiners(src, act::Symbol)::Vector{_AnyRefiner}
    if act == :on_points
        pt = Int(src)
        return [tuple_stab([pt])]
    elseif act == :on_tuples
        return [tuple_stab([Int(x) for x in src])]
    elseif act == :on_sets
        return [set_stab([Int(x) for x in src])]
    elseif act == :on_sets_sets
        return [set_set_stab([[Int(x) for x in inner] for inner in src])]
    elseif act == :on_sets_tuples
        return [set_tuple_stab([[Int(x) for x in inner] for inner in src])]
    elseif act == :on_digraphs
        if src isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(src))
            return [digraph_stab(src)]
        else
            return [digraph_stab([[Int(x) for x in inner] for inner in src])]
        end
    elseif act == :on_tuples_digraphs
        return _AnyRefiner[digraph_stab(d) for d in src]
    elseif act == :on_tuples_tuples
        return _AnyRefiner[tuple_stab([Int(x) for x in inner]) for inner in src]
    elseif act == :on_tuples_sets
        return _AnyRefiner[set_stab([Int(x) for x in inner]) for inner in src]
    else
        error("Unsupported stabilize action: $act")
    end
end

function _transport_to_refiners(src, res, act::Symbol)::Vector{_AnyRefiner}
    if act == :on_points
        return [tuple_transporter([Int(src)], [Int(res)])]
    elseif act == :on_tuples
        return [tuple_transporter([Int(x) for x in src], [Int(x) for x in res])]
    elseif act == :on_sets
        return [set_transporter([Int(x) for x in src], [Int(x) for x in res])]
    elseif act == :on_sets_sets
        return [set_set_transporter([[Int(x) for x in i] for i in src],
                                    [[Int(x) for x in i] for i in res])]
    elseif act == :on_sets_tuples
        return [set_tuple_transporter([[Int(x) for x in i] for i in src],
                                      [[Int(x) for x in i] for i in res])]
    elseif act == :on_digraphs
        if src isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(src))
            return [digraph_transporter(src, res)]
        else
            return [digraph_transporter([[Int(x) for x in i] for i in src],
                                        [[Int(x) for x in i] for i in res])]
        end
    elseif act == :on_tuples_digraphs
        return _AnyRefiner[digraph_transporter(s, t) for (s, t) in zip(src, res)]
    elseif act == :on_tuples_tuples
        return _AnyRefiner[tuple_transporter([Int(x) for x in s], [Int(x) for x in t])
                           for (s, t) in zip(src, res)]
    elseif act == :on_tuples_sets
        return _AnyRefiner[set_transporter([Int(x) for x in s], [Int(x) for x in t])
                           for (s, t) in zip(src, res)]
    else
        error("Unsupported transport action: $act")
    end
end

end # module VoleRefiner
