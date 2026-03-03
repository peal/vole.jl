# Constraints

A **constraint** is a true/false property of permutations such that the set of
permutations satisfying it is a group or a coset thereof. Constraints are the
building blocks of a Vole.jl search: passing a collection of constraints to
`find_group`, `find_representative`, or `find_coset` finds the permutations
satisfying **all** of them simultaneously.

## Group and coset constraints

Most constraints come in pairs: a *group* version (the solution set is a group)
and a *coset* version (the solution set is a coset).

| Group version | Coset version | Meaning |
|---|---|---|
| `stabilize(obj, action)` | `transport(src, tgt, action)` | `obj^g = obj` / `src^g = tgt` |
| `in_group(G)` | `in_coset(C)` | `g ∈ G` / `g ∈ C` |
| `normalize(H)` | *(use `transport`)* | `g` normalizes `H` |
| `centralize(x)` | *(use `transport`)* | `g` centralizes `x` |
| `moved_points(pts)` | N/A | `g ∈ Sym(pts)` |
| `largest_moved_point(k)` | N/A | `g` moves no point `> k` |
| `is_even()` | `is_odd()` | sign of `g` |
| `none()` | N/A | always fails |

## Supported actions

`stabilize` and `transport` accept any of the following actions as their
second (or third) argument. The default is `on_points`.

| Singleton        | GAP action      | Acts on                       |
|------------------|-----------------|-------------------------------|
| `on_points`      | `OnPoints`      | individual points             |
| `on_sets`        | `OnSets`        | sets of points                |
| `on_tuples`      | `OnTuples`      | ordered tuples of points      |
| `on_sets_sets`   | `OnSetsSets`    | sets of sets                  |
| `on_sets_tuples` | `OnSetsTuples`  | sets of tuples                |
| `on_digraphs`    | `OnDigraphs`    | digraphs (vertex relabelling) |
| `on_permuted`    | `Permuted`      | lists (index permutation)     |

## Using `in_group` vs `stabilize`

`in_group(G)` uses orbital graphs (the GBCon algorithm) for stronger pruning
than a plain group membership check. It is the recommended way to restrict
a search to a given group.

`in_group_btkit(G)` uses the simpler BTKit approach (partition-only, no orbital
graphs). Use this when orbital-graph computation is expensive relative to the
search.

Both `in_group_gbcon` and `in_group_btkit` are exported for expert use, but
`in_group` (which defaults to GBCon) is preferred.

## Constraints and the `Constraint` submodule

All constraint constructors are also available via the `Constraint` submodule
for explicit qualification:

```julia
using Vole

# Equivalent:
stabilize([1, 2, 3], on_sets)
Constraint.stabilize([1, 2, 3], on_sets)
```

## Action types

```@docs
AbstractAction
on_points
on_sets
on_tuples
on_sets_sets
on_sets_tuples
on_digraphs
on_permuted
```

## Constraint constructors

```@autodocs
Modules = [Vole.Constraint]
```
