# Vole.jl

**Vole.jl** is a pure-Julia package implementing backtrack search algorithms in
finite permutation groups. It is a Julia port of the
[Vole GAP package](https://github.com/peal/vole), integrated with
[GAP.jl](https://github.com/oscar-system/GAP.jl).

In full generality, Vole.jl can be used to find permutations — groups given by
strong generating sets, cosets thereof, or individual representative elements —
that satisfy conjunctions of particular kinds of properties, or **constraints**.
Problems that can be formulated in this way include, for example:

- Subgroup and coset intersection
- Normaliser and centraliser computation
- Set/tuple/graph stabilizers
- Graph isomorphism and automorphism groups
- Canonical images under group actions

Vole.jl implements the **graph backtracking** framework introduced in
Jefferson, Pfeiffer, Waldecker, Wilson (2021).

## Two interfaces

Vole.jl offers two levels of interface:

**Wrapper functions** (Chapter [Wrapper Functions](@ref)) mirror familiar GAP
functions such as `stabilizer`, `normalizer`, and `intersect`. They are the
easiest way to get started, and are suitable for most users.

**Native interface** (Chapter [Native Interface (VoleFind)](@ref)) exposes the
full power of the engine, allowing multiple constraints to be solved in a
single search. This is more efficient when solving problems that combine several
conditions simultaneously.

See the [Tutorial](@ref) for worked examples of both.

## Quick start

```julia
using Vole, GAP

S5 = GAP.Globals.SymmetricGroup(5)
A5 = GAP.Globals.AlternatingGroup(5)

# Group intersection
intersect(S5, A5)                        # => A5 (order 60)

# Stabilizer of a set
stabilizer(S5, [1, 2, 3], on_sets)       # => group of order 12

# Canonical form: perm + image + automorphism group in one call
cf = canonical_form(S5, [2, 4], on_sets)
cf.perm       # canonical permutation
cf.image      # canonical image of [2,4]
cf.aut_group  # setwise stabilizer of [2,4] in S5

# Digraph automorphism group
D = GAP.Globals.CycleDigraph(5)
automorphism_group(D)                    # => cyclic group of order 5
```

## Actions

Actions are typed singletons exported directly from `Vole`:

| Singleton        | GAP action        | Acts on                          |
|------------------|-------------------|----------------------------------|
| `on_points`      | `OnPoints`        | individual points                |
| `on_sets`        | `OnSets`          | sets of points                   |
| `on_tuples`      | `OnTuples`        | ordered tuples of points         |
| `on_sets_sets`   | `OnSetsSets`      | sets of sets                     |
| `on_sets_tuples` | `OnSetsTuples`    | sets of tuples                   |
| `on_digraphs`    | `OnDigraphs`      | digraphs (vertex relabelling)    |
| `on_permuted`    | `Permuted`        | lists (index permutation)        |

## References

- C. Jefferson, M. Pfeiffer, R. Waldecker, W. A. Wilson (2021).
  *Permutation group algorithms based on directed graphs.*
  Journal of Algebra.

```@index
```
