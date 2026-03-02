# Vole.jl

**Vole.jl** is a pure-Julia package implementing backtrack search algorithms in
finite permutation groups. It is a Julia port of the
[Vole GAP package](https://github.com/peal/vole), integrated with
[GAP.jl](https://github.com/oscar-system/GAP.jl).

It solves problems including:
- Subgroup and coset intersection
- Normaliser and centraliser computation
- Graph isomorphism and automorphism groups
- Canonical images under group actions

## Quick Start

```julia
using Vole, GAP

S5 = GAP.Globals.SymmetricGroup(5)
A5 = GAP.Globals.AlternatingGroup(5)

# Group intersection
intersect(S5, A5)                        # => Group of order 60 (A5)

# Stabilizer of a set
stabilizer(S5, [1, 2, 3], on_sets)       # => Group of order 12

# Canonical form
cf = canonical_form(S5, [2, 4], on_sets)
cf.perm       # canonical permutation
cf.image      # canonical image
cf.aut_group  # automorphism group

# Digraph automorphism
D = GAP.Globals.CycleDigraph(5)
automorphism_group(D)                    # => cyclic group of order 5
```

## Actions

Actions are typed singletons exported directly:

| Singleton        | GAP action      |
|------------------|-----------------|
| `on_points`      | `OnPoints`      |
| `on_sets`        | `OnSets`        |
| `on_tuples`      | `OnTuples`      |
| `on_sets_sets`   | `OnSetsSets`    |
| `on_sets_tuples` | `OnSetsTuples`  |
| `on_digraphs`    | `OnDigraphs`    |

## References

- Jefferson, Pfeiffer, Waldecker, Wilson (2021).
  *Permutation group algorithms based on directed graphs.*
  Journal of Algebra.

```@index
```
