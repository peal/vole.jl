# Vole.jl: High-level wrapper functions
# Ported from gap/wrapper.gi
#
# These functions live in the top-level Vole module and provide
# the high-level API matching GAP's Vole.Xxx functions.

using GAP

# -------------------------------------------------------------------------
# Group operations (GAP library equivalents)
# -------------------------------------------------------------------------

"""
    intersect(permcolls...) -> GAP.GapObj or []

Find the intersection of perm groups and/or right cosets.

Ported from `Vole.Intersection` in GAP.
"""
function intersect(permcolls...)
    colls = (length(permcolls) == 1 && permcolls[1] isa AbstractVector) ?
            permcolls[1] : collect(permcolls)

    isempty(colls) &&
        error("Vole.intersect: at least one perm group or right coset must be given")

    all_valid = all(x -> x isa GAP.GapObj &&
                         (Bool(GAP.Globals.IsPermGroup(x)) || Bool(GAP.Globals.IsRightCoset(x))),
                    colls)
    all_valid || error("Vole.intersect: arguments must be perm groups or right cosets")

    all_groups = all(x -> Bool(GAP.Globals.IsPermGroup(x)), colls)
    if all_groups
        return VoleFind.group(colls...)
    else
        ret = VoleFind.coset(colls...)
        return isnothing(ret) ? GAP.GapObj([]) : ret
    end
end
Intersect = intersect

"""
    stabilizer(G, obj; action=:on_points) -> GAP.GapObj

Find the stabilizer of `obj` in `G` under `action`.

Ported from `Vole.Stabilizer` in GAP.
"""
function stabilizer(G::GAP.GapObj, obj; action::Symbol=:on_points)
    con = Constraint.stabilize(obj, action)
    ret = VoleFind.group(G, con)
    GAP.Globals.SetParent(ret, G)
    return ret
end
stabiliser = stabilizer
Stabilizer = stabilizer
Stabiliser = stabilizer

"""
    normalizer(G, U) -> GAP.GapObj

Find the normalizer of `U` in `G`. `U` may be a perm group or permutation.

Ported from `Vole.Normalizer` in GAP.
"""
function normalizer(G::GAP.GapObj, U)
    Bool(GAP.Globals.IsPermGroup(G)) ||
        error("Vole.normalizer: first argument must be a perm group")

    if U isa GAP.GapObj && Bool(GAP.Globals.IsPermGroup(U))
        ret = VoleFind.group(G, Constraint.normalize(U))
    elseif U isa GAP.GapObj && Bool(GAP.Globals.IsPerm(U))
        ret = VoleFind.group(G, Constraint.normalize(GAP.Globals.Group(U)))
    else
        error("Vole.normalizer: second argument must be a perm group or permutation")
    end
    GAP.Globals.SetParent(ret, G)
    return ret
end
normaliser = normalizer
Normalizer = normalizer
Normaliser = normalizer

"""
    centralizer(G, x) -> GAP.GapObj

Find the centralizer of `x` in `G`. `x` may be a perm group or permutation.

Ported from `Vole.Centralizer` in GAP.
"""
function centralizer(G::GAP.GapObj, x)
    Bool(GAP.Globals.IsPermGroup(G)) ||
        error("Vole.centralizer: first argument must be a perm group")
    (x isa GAP.GapObj && (Bool(GAP.Globals.IsPermGroup(x)) || Bool(GAP.Globals.IsPerm(x)))) ||
        error("Vole.centralizer: second argument must be a perm group or permutation")

    ret = VoleFind.group(G, Constraint.centralize(x))
    GAP.Globals.SetParent(ret, G)
    return ret
end
centraliser = centralizer
Centralizer = centralizer
Centraliser = centralizer

"""
    is_conjugate(G, x, y) -> Bool

Test whether `x` and `y` are conjugate in `G` (both perms or both groups).

Ported from `Vole.IsConjugate` in GAP.
"""
function is_conjugate(G::GAP.GapObj, x, y)
    Bool(GAP.Globals.IsPermGroup(G)) ||
        error("Vole.is_conjugate: first argument must be a perm group")

    both_perms   = x isa GAP.GapObj && y isa GAP.GapObj &&
                   Bool(GAP.Globals.IsPerm(x)) && Bool(GAP.Globals.IsPerm(y))
    both_groups  = x isa GAP.GapObj && y isa GAP.GapObj &&
                   Bool(GAP.Globals.IsPermGroup(x)) && Bool(GAP.Globals.IsPermGroup(y))
    (both_perms || both_groups) ||
        error("Vole.is_conjugate: second and third arguments must both be " *
              "permutations or both be perm groups")

    return !isnothing(representative_action(G, x, y))
end
IsConjugate = is_conjugate

"""
    representative_action(G, x, y; action=:on_points) -> GAP.GapObj or nothing

Find a permutation in `G` mapping `x` to `y`, or `nothing` if none exists.

Ported from `Vole.RepresentativeAction` in GAP.
"""
function representative_action(G::GAP.GapObj, x, y; action::Symbol=:on_points)
    Bool(GAP.Globals.IsPermGroup(G)) ||
        error("Vole.representative_action: first argument must be a perm group")
    return VoleFind.representative(G, Constraint.transport(x, y, action))
end
RepresentativeAction = representative_action

"""
    two_closure(G) -> GAP.GapObj

Compute the two-closure of the perm group `G`.

Requires the OrbitalGraphs GAP package.

Ported from `Vole.TwoClosure` in GAP.
"""
function two_closure(G::GAP.GapObj)
    Bool(GAP.Globals.IsPermGroup(G)) ||
        error("Vole.two_closure: argument must be a perm group")

    points = [Int(x) for x in GAP.Globals.MovedPoints(G)]

    if !Bool(GAP.Globals.IsPackageLoaded(GAP.GapObj("orbitalgraphs")))
        error("Vole.two_closure requires the OrbitalGraphs GAP package")
    end

    digraphs = GAP.Globals.OrbitalGraphs(G)
    if length(digraphs) == 1
        return GAP.Globals.SymmetricGroup(GAP.GapObj(points))
    else
        digraph_con = Constraint.stabilize(digraphs, :on_tuples_digraphs)
        return VoleFind.group(Constraint.moved_points(points), digraph_con)
    end
end
TwoClosure = two_closure

# -------------------------------------------------------------------------
# Canonical image (images package equivalent)
# -------------------------------------------------------------------------

"""
    canonical_perm(G, obj; action=:on_points) -> GAP.GapObj

Find the canonical permutation of `obj` under the action of `G`.

Ported from `Vole.CanonicalPerm` in GAP.
"""
function canonical_perm(G::GAP.GapObj, obj; action::Symbol=:on_points)
    Bool(GAP.Globals.IsPermGroup(G)) ||
        error("Vole.canonical_perm: first argument must be a perm group")
    ret = VoleFind.canonical(G, Constraint.stabilize(obj, action))
    return ret.canonical
end
CanonicalPerm = canonical_perm
canonical_image_perm = canonical_perm
CanonicalImagePerm = canonical_perm

"""
    canonical_image(G, obj; action=:on_points) -> same type as obj

Find the canonical image of `obj` under the action of `G`.

Ported from `Vole.CanonicalImage` in GAP.
"""
function canonical_image(G::GAP.GapObj, obj; action::Symbol=:on_points)
    x = canonical_perm(G, obj; action=action)
    action_func = _gap_action(action)
    return action_func(obj, x)
end
CanonicalImage = canonical_image

# -------------------------------------------------------------------------
# Digraph operations (Digraphs package equivalent)
# -------------------------------------------------------------------------

"""
    automorphism_group(D) -> GAP.GapObj

Find the automorphism group of digraph `D`.

Ported from `Vole.AutomorphismGroup` in GAP.
"""
function automorphism_group(D)
    (D isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D))) ||
        error("Vole.automorphism_group: argument must be a digraph")
    n = Int(GAP.Globals.DigraphNrVertices(D))
    G = GAP.Globals.SymmetricGroup(n)
    return stabilizer(G, D; action=:on_digraphs)
end
AutomorphismGroup = automorphism_group

"""
    canonical_digraph(D) -> GAP.GapObj

Find the canonical form of digraph `D`.

Ported from `Vole.CanonicalDigraph` in GAP.
"""
function canonical_digraph(D)
    (D isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D))) ||
        error("Vole.canonical_digraph: argument must be a digraph")
    n = Int(GAP.Globals.DigraphNrVertices(D))
    G = GAP.Globals.SymmetricGroup(n)
    return canonical_image(G, D; action=:on_digraphs)
end
CanonicalDigraph = canonical_digraph

"""
    digraph_canonical_labelling(D) -> GAP.GapObj

Find the canonical labelling permutation of digraph `D`.

Ported from `Vole.DigraphCanonicalLabelling` in GAP.
"""
function digraph_canonical_labelling(D)
    (D isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D))) ||
        error("Vole.digraph_canonical_labelling: argument must be a digraph")
    n = Int(GAP.Globals.DigraphNrVertices(D))
    G = GAP.Globals.SymmetricGroup(n)
    return canonical_perm(G, D; action=:on_digraphs)
end
DigraphCanonicalLabelling = digraph_canonical_labelling

"""
    isomorphism_digraphs(D1, D2) -> GAP.GapObj or nothing

Find an isomorphism from digraph `D1` to `D2`, or `nothing` if none exists.

Ported from `Vole.IsomorphismDigraphs` in GAP.
"""
function isomorphism_digraphs(D1, D2)
    (D1 isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D1)) &&
     D2 isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D2))) ||
        error("Vole.isomorphism_digraphs: arguments must be digraphs")
    return VoleFind.representative(Constraint.transport(D1, D2, :on_digraphs))
end
IsomorphismDigraphs = isomorphism_digraphs

"""
    is_isomorphic_digraph(D1, D2) -> Bool

Test whether digraphs `D1` and `D2` are isomorphic.

Ported from `Vole.IsIsomorphicDigraph` in GAP.
"""
function is_isomorphic_digraph(D1, D2)
    (D1 isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D1)) &&
     D2 isa GAP.GapObj && Bool(GAP.Globals.IsDigraph(D2))) ||
        error("Vole.is_isomorphic_digraph: arguments must be digraphs")
    return !isnothing(isomorphism_digraphs(D1, D2))
end
IsIsomorphicDigraph = is_isomorphic_digraph

# -------------------------------------------------------------------------
# Internal helpers
# -------------------------------------------------------------------------

"""Map action symbol to a GAP action function."""
function _gap_action(action::Symbol)
    if action == :on_points
        (obj, p) -> GAP.Globals.OnPoints(obj, p)
    elseif action == :on_sets
        (obj, p) -> GAP.Globals.OnSets(obj, p)
    elseif action == :on_tuples
        (obj, p) -> GAP.Globals.OnTuples(obj, p)
    elseif action == :on_digraphs
        (obj, p) -> GAP.Globals.OnDigraphs(obj, p)
    elseif action == :on_sets_sets
        (obj, p) -> GAP.Globals.OnSetsSets(obj, p)
    elseif action == :on_sets_tuples
        (obj, p) -> GAP.Globals.OnSetsTuples(obj, p)
    else
        error("Unknown action: $action")
    end
end
