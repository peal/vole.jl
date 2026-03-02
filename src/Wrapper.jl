# Wrapper.jl — High-level convenience wrappers around VoleFind.

using GAP

# ─── Validation helper ────────────────────────────────────────────────────────

function _require_group(x, fname)
    isnothing(x) && error("$fname: argument must not be nothing")
    x
end

# ─── CanonicalForm ────────────────────────────────────────────────────────────

"""
    CanonicalForm

Result of a canonical computation.

## Fields
- `perm`      — canonical permutation `c ∈ G` such that `action(obj, c)` is canonical
- `image`     — canonical image `action(obj, c)`
- `aut_group` — automorphism group (stabilizer of the canonical image in `G`)
"""
struct CanonicalForm
    perm::Any       # GAP permutation
    image::Any      # canonical image (same type as input object)
    aut_group::Any  # GAP permutation group
end

# ─── stabilizer ───────────────────────────────────────────────────────────────

"""
    stabilizer(G, obj, action=on_points) → GAP group

Find the stabilizer of `obj` in `G` under `action`.
"""
function stabilizer(G, obj, action::AbstractAction = on_points)
    _require_group(G, "Vole.stabilizer")
    VoleFind.group(InGroupConstraint(G), StabilizeConstraint(obj, action))
end

# ─── normalizer ───────────────────────────────────────────────────────────────

"""
    normalizer(G, U) → GAP group

Find the normalizer of `U` in `G`.
"""
function normalizer(G, U)
    _require_group(G, "Vole.normalizer")
    _require_group(U, "Vole.normalizer")
    VoleFind.group(InGroupConstraint(G), NormalizeConstraint(U))
end

# ─── centralizer ──────────────────────────────────────────────────────────────

"""
    centralizer(G, x) → GAP group

Find the centralizer of `x` in `G`.
"""
function centralizer(G, x)
    _require_group(G, "Vole.centralizer")
    _require_group(x, "Vole.centralizer")
    VoleFind.group(InGroupConstraint(G), CentralizeConstraint(x))
end

# ─── is_conjugate ─────────────────────────────────────────────────────────────

"""
    is_conjugate(G, x, y) → Bool

Test whether `x` and `y` are conjugate in `G`.
"""
function is_conjugate(G, x, y)
    _require_group(G, "Vole.is_conjugate")
    result = VoleFind.representative(
        InGroupConstraint(G),
        TransportConstraint(x, y, on_points)
    )
    result !== nothing
end

# ─── representative_action ────────────────────────────────────────────────────

"""
    representative_action(G, x, y, action=on_points) → GAP perm or nothing

Find a permutation in `G` mapping `x` to `y`, or `nothing` if none exists.
"""
function representative_action(G, x, y, action::AbstractAction = on_points)
    _require_group(G, "Vole.representative_action")
    VoleFind.representative(
        InGroupConstraint(G),
        TransportConstraint(x, y, action)
    )
end

# ─── two_closure ──────────────────────────────────────────────────────────────

"""
    two_closure(G) → GAP group

Compute the two-closure of the perm group `G`: the largest group with the same
orbits on ordered pairs (2-orbits) as `G`.
"""
function two_closure(G)
    Bool(GAP.Globals.IsPermGroup(G)) ||
        error("Vole.two_closure: argument must be a perm group")
    pts_gap = GAP.Globals.MovedPoints(G)
    points  = sort(collect(Int, GAP.gap_to_julia(pts_gap)))

    # Trivial or single-point support: no ordered pairs, two-closure = Sym(points)
    if length(points) < 2
        return isempty(points) ? GAP.Globals.TrivialSubgroup(GAP.Globals.SymmetricGroup(1)) :
                                 GAP.Globals.SymmetricGroup(pts_gap)
    end

    n = maximum(points)
    digraphs = _orbital_graphs(G, points, n)

    if length(digraphs) <= 1
        # 0 orbitals (impossible here) or 1 orbital (2-transitive): Sym(points)
        return GAP.Globals.SymmetricGroup(pts_gap)
    end

    # Find the group stabilizing all orbital graphs, restricted to moved points of G
    constraints = AbstractConstraint[MovedPointsConstraint(points)]
    for dg in digraphs
        push!(constraints, StabilizeConstraint(dg, on_digraphs))
    end
    vole_group(constraints...)
end

"""
    _orbital_graphs(group, points, n) → Vector{Digraph}

All orbital graphs of `group` on `points` (within a domain of size `n`).
Computes the orbits of `group` on ordered pairs of distinct points.
"""
function _orbital_graphs(group, points::Vector{Int}, n::Int)
    length(points) < 2 && return Digraph[]
    pairs_gap = GAP.GapObj([[i, j] for i in points for j in points if i != j], true)
    orbs_gap  = GAP.Globals.Orbits(group, pairs_gap, GAP.Globals.OnPairs)
    digraphs  = Digraph[]
    for orb_gap in orbs_gap
        adj = [Int[] for _ in 1:n]
        for pair_gap in orb_gap
            pair = Vector{Int}(GAP.gap_to_julia(pair_gap))
            push!(adj[pair[1]], pair[2])
        end
        push!(digraphs, digraph_from_adj(adj))
    end
    digraphs
end

# ─── canonical_perm ───────────────────────────────────────────────────────────

"""
    canonical_perm(G, obj, action=on_points) → GAP perm

Find the canonical permutation of `obj` in `G` under `action`.
"""
function canonical_perm(G, obj, action::AbstractAction = on_points)
    _require_group(G, "Vole.canonical_perm")
    VoleFind.canonical_perm(G, StabilizeConstraint(obj, action))
end

# ─── canonical_image ──────────────────────────────────────────────────────────

"""
    canonical_image(G, obj, action=on_points) → (same type as obj)

Find the canonical image of `obj` in `G` under `action`.
"""
function canonical_image(G, obj, action::AbstractAction = on_points)
    c = canonical_perm(G, obj, action)
    _apply_gap_action(c, obj, action)
end

# ─── canonical_form ───────────────────────────────────────────────────────────

"""
    canonical_form(G, obj, action=on_points) → CanonicalForm

Compute canonical permutation, canonical image, and automorphism group together.
"""
function canonical_form(G, obj, action::AbstractAction = on_points)
    _require_group(G, "Vole.canonical_form")
    result = VoleFind.canonical(G, StabilizeConstraint(obj, action))
    c      = result.canonical
    img    = _apply_gap_action(c, obj, action)
    CanonicalForm(c, img, result.group)
end

# ─── automorphism_group ───────────────────────────────────────────────────────

"""
    automorphism_group(D) → GAP group

Find the automorphism group of digraph `D`.
"""
function automorphism_group(D)
    isnothing(D) && error("Vole.automorphism_group: argument must be a digraph (got nothing)")
    (D isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D))) ||
        error("Vole.automorphism_group: argument must be a digraph")
    dg = _to_digraph(D)
    VoleFind.group(VoleRefiner.digraph_stab(dg))
end

# ─── canonical_digraph ────────────────────────────────────────────────────────

"""
    canonical_digraph(D) → GAP digraph

Find the canonical form of digraph `D` under all vertex permutations.
"""
function canonical_digraph(D)
    (D isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D))) ||
        error("Vole.canonical_digraph: argument must be a digraph")
    n = Int(GAP.gap_to_julia(GAP.Globals.DigraphNrVertices(D)))
    G = GAP.Globals.SymmetricGroup(n)
    canonical_image(G, D, on_digraphs)
end

# ─── digraph_canonical_labelling ─────────────────────────────────────────────

"""
    digraph_canonical_labelling(D) → GAP perm

Find the canonical labelling permutation of digraph `D`.
"""
function digraph_canonical_labelling(D)
    (D isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D))) ||
        error("Vole.digraph_canonical_labelling: argument must be a digraph")
    dg = _to_digraph(D)
    VoleFind.canonical_perm(
        VoleRefiner.in_symmetric_group(dg.n),
        VoleRefiner.digraph_stab(dg)
    )
end

# ─── isomorphism_digraphs ─────────────────────────────────────────────────────

"""
    isomorphism_digraphs(D1, D2) → GAP perm or nothing

Find an isomorphism from `D1` to `D2`, or `nothing`.
"""
function isomorphism_digraphs(D1, D2)
    isnothing(D1) && error("Vole.isomorphism_digraphs: arguments must be digraphs (got nothing)")
    isnothing(D2) && error("Vole.isomorphism_digraphs: arguments must be digraphs (got nothing)")
    (D1 isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D1)) &&
     D2 isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D2))) ||
        error("Vole.isomorphism_digraphs: arguments must be digraphs")
    dg1 = _to_digraph(D1)
    dg2 = _to_digraph(D2)
    VoleFind.representative(VoleRefiner.digraph_transporter(dg1, dg2))
end

# ─── is_isomorphic_digraph ────────────────────────────────────────────────────

"""
    is_isomorphic_digraph(D1, D2) → Bool

Test whether digraphs `D1` and `D2` are isomorphic.
"""
function is_isomorphic_digraph(D1, D2)
    !isnothing(isomorphism_digraphs(D1, D2))
end

# ─── Helpers ─────────────────────────────────────────────────────────────────

"""Apply a GAP action to get the canonical image."""
function _apply_gap_action(gap_perm, obj, action::AbstractAction)
    gap_obj    = obj isa GAP.GapObj ? obj : GAP.GapObj(obj)
    gap_action = _action_to_gap(action)
    gap_action(gap_obj, gap_perm)
end
