# VoleFind.jl — Core Vole search interface.
# Delegates to the Julia backtrack search engine.

"""
    VoleFind

Core Vole search interface. Each function solves a search problem defined by
a collection of Julia constraints/refiners, using the Julia backtrack search engine.

## Example
```julia
using Vole, GAP

S = [2, 3, 4]

# Find the stabilizer of S in Sym(5) under OnSets
VoleFind.group(Constraint.stabilize(S, :on_sets))

# Find a permutation mapping [1,2] to [3,4]
VoleFind.representative(Constraint.transport([1,2], [3,4], :on_sets))
```
"""
module VoleFind

using ..Vole: vole_group, vole_representative, vole_coset, vole_canonical,
              AbstractConstraint, AbstractRefiner, RefinerConstraint,
              InGroupConstraint, InCosetConstraint, LargestMovedPointConstraint,
              _to_int_vec

# ─── argument normalisation ───────────────────────────────────────────────────

"""
Wrap a GAP group / coset (or any non-constraint) in the appropriate constraint.
Integer arguments are treated as LargestMovedPointConstraint(k).
`nothing` raises an error.
"""
function _normalise_arg(x)
    x isa AbstractConstraint && return x
    x isa AbstractRefiner    && return RefinerConstraint(x)
    isnothing(x) && error("VoleFind: argument must be a constraint, refiner, or group (got nothing)")
    x isa Integer && return LargestMovedPointConstraint(Int(x))
    # Distinguish GAP right cosets from GAP groups
    try
        if x isa GAP.GapObj && Bool(GAP.Globals.IsRightCoset(x))
            return InCosetConstraint(x)
        end
    catch
    end
    InGroupConstraint(x)
end

"""
Extract constraints and domain-size hint from `args`.
Integer args contribute to the domain size (max of all integers + `points`).
All other args are normalised to AbstractConstraint.
"""
function _extract(args, points::Int)
    n = points
    constraints = AbstractConstraint[]
    for a in args
        if a isa Integer
            n = max(n, Int(a))
        else
            push!(constraints, _normalise_arg(a))
        end
    end
    # If no real constraints remain, add a trivial one so search has a domain
    if isempty(constraints)
        push!(constraints, LargestMovedPointConstraint(max(n, 2)))
    end
    constraints, n
end

# ─── VoleFind.representative ─────────────────────────────────────────────────

"""
    representative(args...; points=0) → GAP permutation or nothing

Find a permutation satisfying all given constraints, or `nothing` if none exists.

Each argument can be a GAP perm group, a GAP right coset, an integer (treated as
a domain-size bound), an `AbstractConstraint`, or an `AbstractRefiner`.
`points` explicitly sets the domain size.
"""
function representative(args...; points::Int = 0)
    isempty(args) && error("VoleFind.representative: at least one argument required")
    constraints, n = _extract(args, points)
    vole_representative(constraints...; n=n)
end

const rep           = representative
const Representative = representative
const Rep           = representative

# ─── VoleFind.group ───────────────────────────────────────────────────────────

"""
    group(args...; points=0) → GAP permutation group

Find the group of permutations satisfying all given constraints.
"""
function group(args...; points::Int = 0)
    isempty(args) && error("VoleFind.group: at least one argument required")
    constraints, n = _extract(args, points)
    vole_group(constraints...; n=n)
end

const Group = group

# ─── VoleFind.coset ───────────────────────────────────────────────────────────

"""
    coset(args...; points=0) → GAP right coset or nothing

Find the right coset of permutations satisfying all given constraints,
or `nothing` if the coset is empty.
"""
function coset(args...; points::Int = 0)
    isempty(args) && error("VoleFind.coset: at least one argument required")
    constraints, n = _extract(args, points)
    vole_coset(constraints...; n=n)
end

const Coset = coset

# ─── VoleFind.canonical ───────────────────────────────────────────────────────

"""
    canonical(G, args...; points=0) → NamedTuple{(:group, :canonical)}

Find the canonical permutation and automorphism group.
The first argument `G` must be a permutation group or `in_group` constraint.
Returns `(group=..., canonical=...)`.
"""
function canonical(G, args...; points::Int = 0)
    isempty(args) && error("VoleFind.canonical: at least two arguments required")
    first_c = _normalise_arg(G)
    rest_constraints, n = _extract(args, points)
    vole_canonical(first_c, rest_constraints...; n=n)
end

const Canonical = canonical

"""
    canonical_perm(G, args...; points=0) → GAP permutation

Return just the canonical permutation from `canonical`.
"""
function canonical_perm(G, args...; points::Int = 0)
    canonical(G, args...; points=points).canonical
end

const CanonicalPerm = canonical_perm

end # module VoleFind
