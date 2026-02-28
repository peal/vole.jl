# Vole.jl

**Vole.jl** is a Julia package implementing backtrack search algorithms in finite
permutation groups. It is a Julia port of the [Vole GAP package](https://github.com/peal/vole),
using a high-performance Rust engine for the core search.

## Features

- Subgroup and coset intersection
- Normaliser and centraliser computation
- Graph automorphism groups and canonical labellings
- Graph isomorphism testing
- Canonical images under arbitrary group actions
- Extensible constraint/refiner system

## Requirements

- Julia ≥ 1.9
- [GAP.jl](https://github.com/oscar-system/GAP.jl) (≥ 0.10)
- Rust/cargo (for building the Rust engine)

## Installation

```julia
using Pkg
Pkg.add(url="https://github.com/peal/Vole.jl")
```

Or for development:
```julia
Pkg.develop(path="/path/to/Vole.jl")
Pkg.build("Vole")
```

## Quick Start

```julia
using Vole, GAP

# Set up groups
S5 = GAP.Globals.SymmetricGroup(5)
A5 = GAP.Globals.AlternatingGroup(5)

# Intersection of two groups
G = VoleFind.group(S5, A5)
# => Group of order 60 (= A5)

# Stabilizer of a set
H = Vole.stabilizer(S5, GAP.GapObj([1, 2, 3]); action=:on_sets)
# => Group of order 12

# Digraph automorphism group
D = GAP.Globals.CycleDigraph(5)
Aut = Vole.automorphism_group(D)
# => Group of order 5

# Canonical labelling of a digraph
p = Vole.digraph_canonical_labelling(D)
# => A permutation (the canonical labelling)

# Check isomorphism
D2 = GAP.Globals.Digraph(GAP.GapObj([[4], [3], [1], [2]]))
Vole.is_isomorphic_digraph(D2, GAP.Globals.CycleDigraph(4))
# => true
```

## API

### VoleFind (Native Interface)

```julia
VoleFind.representative(constraints...; points=nothing)  # Find one permutation or nothing
VoleFind.group(constraints...; points=nothing)           # Find a group
VoleFind.coset(constraints...; points=nothing)           # Find a coset or nothing
VoleFind.canonical(G, constraints...; points=nothing)    # Find canonical form
VoleFind.canonical_perm(G, constraints...; points=nothing)  # Just the canonical perm
```

### Constraints

```julia
Constraint.stabilize(obj, action)            # obj^g = obj
Constraint.transport(source, result, action) # source^g = result
Constraint.in_group(G)                       # g ∈ G
Constraint.in_coset(C)                       # g ∈ C
Constraint.normalize(H)                      # g normalizes H
Constraint.centralize(x)                     # g centralizes x
Constraint.moved_points(pts)                 # g ∈ Sym(pts)
Constraint.largest_moved_point(k)            # g moves no point > k
Constraint.is_even()                         # g ∈ Alt(n)
Constraint.is_odd()                          # sign(g) = -1
Constraint.none()                            # no solution
```

Actions: `:on_points`, `:on_sets`, `:on_tuples`, `:on_sets_sets`,
         `:on_sets_tuples`, `:on_digraphs`, `:on_tuples_digraphs`

### Wrappers

```julia
Vole.intersect(groups_or_cosets...)
Vole.stabilizer(G, obj; action=:on_points)
Vole.normalizer(G, H)
Vole.centralizer(G, x)
Vole.is_conjugate(G, x, y)
Vole.representative_action(G, x, y; action=:on_points)
Vole.canonical_perm(G, obj; action=:on_points)
Vole.canonical_image(G, obj; action=:on_points)
Vole.automorphism_group(D)
Vole.canonical_digraph(D)
Vole.digraph_canonical_labelling(D)
Vole.isomorphism_digraphs(D1, D2)
Vole.is_isomorphic_digraph(D1, D2)
```

## References

- C. Jefferson, M. Pfeiffer, R. Waldecker, W. A. Wilson (2021).
  *Permutation group algorithms based on directed graphs*.
  Journal of Algebra.

## License

MPL-2.0
