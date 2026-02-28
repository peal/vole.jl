# Vole.jl: High-level wrapper functions
# Ported from gap/wrapper.gi

using GAP

# These functions live directly in the Vole module (the top-level module)
# and mirror the GAP `Vole.Xxx` record functions.

"""
    intersect(groups_or_cosets...) -> GAP.GapObj or nothing

Find the intersection of perm groups and/or right cosets.
If all arguments are groups, returns a group.
If any is a coset, returns the intersecting coset (or `nothing` if empty).

Ported from `Vole.Intersection` in GAP.
"""
function intersect(permcolls...)
    colls = if length(permcolls) == 1 && permcolls[1] isa AbstractVector
        permcolls[1]
    else
        collect(permcolls)
    end

    if isempty(colls)
        error("Vole.intersect: At least one perm group or right coset must be given")
    end

    all_groups = all(x -> x isa GAP.GapObj && GAP.Globals.IsPermGroup(x), colls)
    all_valid = all(x -> x isa GAP.GapObj &&
                        (GAP.Globals.IsPermGroup(x) || GAP.Globals.IsRightCoset(x)), colls)

    if !all_valid
        error("Vole.intersect: All arguments must be perm groups or right cosets of perm groups")
    end

    if all_groups
        return VoleFind.group(colls...)
    else
        ret = VoleFind.coset(colls...)
        return isnothing(ret) ? GAP.Globals.EmptyList : ret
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

Find the normalizer of `U` in `G`.
`U` may be a perm group or a permutation.

Ported from `Vole.Normalizer` in GAP.
"""
function normalizer(G::GAP.GapObj, U)
    if !isa(G, GAP.GapObj) || !GAP.Globals.IsPermGroup(G)
        error("Vole.normalizer: The first argument must be a perm group")
    end
    if U isa GAP.GapObj && GAP.Globals.IsPermGroup(U)
        ret = VoleFind.group(G, Constraint.normalize(U))
    elseif U isa GAP.GapObj && GAP.Globals.IsPerm(U)
        ret = VoleFind.group(G, Constraint.normalize(GAP.Globals.Group(U)))
    else
        error("Vole.normalizer: The second argument must be a perm group or a permutation")
    end
    GAP.Globals.SetParent(ret, G)
    return ret
end
normaliser = normalizer
Normalizer = normalizer
Normaliser = normalizer

"""
    centralizer(G, x) -> GAP.GapObj

Find the centralizer of `x` in `G`.
`x` may be a perm group or a permutation.

Ported from `Vole.Centralizer` in GAP.
"""
function centralizer(G::GAP.GapObj, x)
    if !isa(G, GAP.GapObj) || !GAP.Globals.IsPermGroup(G)
        error("Vole.centralizer: The first argument must be a perm group")
    end
    if !(x isa GAP.GapObj && (GAP.Globals.IsPermGroup(x) || GAP.Globals.IsPerm(x)))
        error("Vole.centralizer: The second argument must be a perm group or a permutation")
    end
    ret = VoleFind.group(G, Constraint.centralize(x))
    GAP.Globals.SetParent(ret, G)
    return ret
end
centraliser = centralizer
Centralizer = centralizer
Centraliser = centralizer

"""
    is_conjugate(G, x, y) -> Bool

Test whether `x` and `y` are conjugate in `G`.
`x` and `y` may both be permutations or both be perm groups.

Ported from `Vole.IsConjugate` in GAP.
"""
function is_conjugate(G::GAP.GapObj, x, y)
    if !isa(G, GAP.GapObj) || !GAP.Globals.IsPermGroup(G)
        error("Vole.is_conjugate: The first argument must be a perm group")
    end
    both_perms = x isa GAP.GapObj && y isa GAP.GapObj &&
                 GAP.Globals.IsPerm(x) && GAP.Globals.IsPerm(y)
    both_groups = x isa GAP.GapObj && y isa GAP.GapObj &&
                  GAP.Globals.IsPermGroup(x) && GAP.Globals.IsPermGroup(y)
    if !both_perms && !both_groups
        error("Vole.is_conjugate: The second and third arguments must " *
              "either be both permutations or both perm groups")
    end
    return !isnothing(representative_action(G, x, y))
end
IsConjugate = is_conjugate

"""
    representative_action(G, x, y; action=:on_points) -> GAP.GapObj or nothing

Find a permutation in `G` that maps `x` to `y` under `action`, or `nothing`.

Ported from `Vole.RepresentativeAction` in GAP.
"""
function representative_action(G::GAP.GapObj, x, y; action::Symbol=:on_points)
    if !isa(G, GAP.GapObj) || !GAP.Globals.IsPermGroup(G)
        error("Vole.representative_action: The first argument must be a perm group")
    end
    return VoleFind.representative(G, Constraint.transport(x, y, action))
end
RepresentativeAction = representative_action

"""
    two_closure(G) -> GAP.GapObj

Compute the two-closure of the perm group `G`.

Ported from `Vole.TwoClosure` in GAP.
"""
function two_closure(G::GAP.GapObj)
    if !GAP.Globals.IsPermGroup(G)
        error("Vole.two_closure: The argument must be a perm group")
    end

    points = [Int(x) for x in GAP.Globals.MovedPoints(G)]

    # Try to use OrbitalGraphs package if available
    if GAP.Globals.IsPackageLoaded(GAP.GapObj("orbitalgraphs"))
        func = GAP.Globals.OrbitalGraphs
        digraphs = func(G)
        if length(digraphs) == 1
            return GAP.Globals.SymmetricGroup(GAP.GapObj(points))
        else
            digraph_con = Constraint.stabilize(digraphs, :on_tuples_digraphs)
            return VoleFind.group(Constraint.moved_points(points), digraph_con)
        end
    else
        error("Vole.two_closure requires the OrbitalGraphs GAP package to be loaded")
    end
end
TwoClosure = two_closure

# ============================================================
# Canonical image wrappers (images package equivalent)
# ============================================================

"""
    canonical_perm(G, obj; action=:on_points) -> GAP.GapObj

Find the canonical permutation of `obj` under the action of `G`.

Ported from `Vole.CanonicalPerm` in GAP.
"""
function canonical_perm(G::GAP.GapObj, obj; action::Symbol=:on_points)
    if !GAP.Globals.IsPermGroup(G)
        error("Vole.canonical_perm: The first argument must be a perm group")
    end
    ret = VoleFind.canonical(G, Constraint.stabilize(obj, action))
    return ret.canonical
end
CanonicalPerm = canonical_perm
canonical_image_perm = canonical_perm
CanonicalImagePerm = canonical_perm

"""
    canonical_image(G, obj, action=:on_points) -> same type as obj

Find the canonical image of `obj` under the action of `G`.
Returns the image of `obj` under the canonical permutation.

Ported from `Vole.CanonicalImage` in GAP.
"""
function canonical_image(G::GAP.GapObj, obj; action::Symbol=:on_points)
    x = canonical_perm(G, obj; action=action)
    # Apply action: call the GAP action function
    action_func = _symbol_to_gap_action(action)
    return action_func(obj, x)
end
CanonicalImage = canonical_image

# ============================================================
# Digraph wrappers
# ============================================================

"""
    automorphism_group(D) -> GAP.GapObj

Find the automorphism group of digraph `D`.

Ported from `Vole.AutomorphismGroup` in GAP.
"""
function automorphism_group(D)
    if !(D isa GAP.GapObj && GAP.Globals.IsDigraph(D))
        error("Vole.automorphism_group: The first argument must be a digraph")
    end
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
    if !(D isa GAP.GapObj && GAP.Globals.IsDigraph(D))
        error("Vole.canonical_digraph: The first argument must be a digraph")
    end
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
    if !(D isa GAP.GapObj && GAP.Globals.IsDigraph(D))
        error("Vole.digraph_canonical_labelling: The first argument must be a digraph")
    end
    n = Int(GAP.Globals.DigraphNrVertices(D))
    G = GAP.Globals.SymmetricGroup(n)
    return canonical_perm(G, D; action=:on_digraphs)
end
DigraphCanonicalLabelling = digraph_canonical_labelling

"""
    isomorphism_digraphs(D1, D2) -> GAP.GapObj or nothing

Find an isomorphism from digraph `D1` to `D2`, or `nothing`.

Ported from `Vole.IsomorphismDigraphs` in GAP.
"""
function isomorphism_digraphs(D1, D2)
    if !(D1 isa GAP.GapObj && GAP.Globals.IsDigraph(D1)) ||
       !(D2 isa GAP.GapObj && GAP.Globals.IsDigraph(D2))
        error("Vole.isomorphism_digraphs: The arguments must be digraphs")
    end
    return VoleFind.representative(Constraint.transport(D1, D2, :on_digraphs))
end
IsomorphismDigraphs = isomorphism_digraphs

"""
    is_isomorphic_digraph(D1, D2) -> Bool

Test whether digraphs `D1` and `D2` are isomorphic.

Ported from `Vole.IsIsomorphicDigraph` in GAP.
"""
function is_isomorphic_digraph(D1, D2)
    if !(D1 isa GAP.GapObj && GAP.Globals.IsDigraph(D1)) ||
       !(D2 isa GAP.GapObj && GAP.Globals.IsDigraph(D2))
        error("Vole.is_isomorphic_digraph: The arguments must be digraphs")
    end
    return !isnothing(isomorphism_digraphs(D1, D2))
end
IsIsomorphicDigraph = is_isomorphic_digraph

# ============================================================
# Internal helpers
# ============================================================

"""
    _symbol_to_gap_action(action::Symbol) -> Function

Convert a Julia action symbol to the corresponding GAP action function.
"""
function _symbol_to_gap_action(action::Symbol)
    if action == :on_points
        return (obj, p) -> GAP.Globals.OnPoints(obj, p)
    elseif action == :on_sets
        return (obj, p) -> GAP.Globals.OnSets(obj, p)
    elseif action == :on_tuples
        return (obj, p) -> GAP.Globals.OnTuples(obj, p)
    elseif action == :on_digraphs
        return (obj, p) -> GAP.Globals.OnDigraphs(obj, p)
    elseif action == :on_sets_sets
        return (obj, p) -> GAP.Globals.OnSetsSets(obj, p)
    elseif action == :on_sets_tuples
        return (obj, p) -> GAP.Globals.OnSetsTuples(obj, p)
    else
        error("Unknown action: $action")
    end
end
