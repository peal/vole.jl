# Native Interface (VoleFind)

The `VoleFind` module provides the native low-level interface to Vole.jl,
analogous to the `VoleFind` record in the GAP package. It is accessible as:

- `VoleFind.group(...)` / `VoleFind.coset(...)` / `VoleFind.representative(...)`
- Top-level aliases: `find_group`, `find_coset`, `find_representative`

## Concept

A search is specified by a collection of **constraints** that together define the
permutations of interest. The name of the function determines the *kind* of
result returned:

| Function | Returns |
|---|---|
| `find_group` | the group of all solutions |
| `find_representative` | one solution, or `nothing` |
| `find_coset` | the right coset of all solutions, or `nothing` |
| `VoleFind.canonical` | `(group=..., canonical=...)` named tuple |

Vole.jl solves all constraints in a **single backtrack search**, which is more
efficient than solving them sequentially (as separate calls to `stabilizer`,
`normalizer`, `intersect`, etc.).

## Choosing a result type

Use `find_group` when the set of solutions is known to form a group (e.g. a
stabilizer, normalizer, or intersection of groups).

Use `find_representative` when you just want to know whether a solution exists
(e.g. testing conjugacy or graph isomorphism), and optionally what it is.

Use `find_coset` when the solution set is a coset (e.g. a transport between
two sets or graphs).

## Domain size

Vole.jl must determine a finite ``n`` such that the search takes place within
``\mathrm{Sym}(\{1,\ldots,n\})``. It infers this automatically from the
constraints: for example, `in_group(G)` contributes `LargestMovedPoint(G)`,
and `stabilize(set, on_sets)` contributes `maximum(set)`. You can override
with the `points` keyword argument if needed.

## The `VoleFind.canonical` function

`VoleFind.canonical(G, constraints...)` finds the canonical permutation of an
object under a group action and simultaneously computes the automorphism group,
all in one search. It returns a named tuple `(group=..., canonical=...)`.

This is the function that `canonical_perm`, `canonical_image`, and
`canonical_form` all call internally.

## Top-level aliases

`find_group`, `find_representative`, and `find_coset` are top-level aliases for
`VoleFind.group`, `VoleFind.representative`, and `VoleFind.coset`, respectively.

```@docs
find_group
find_representative
find_coset
```

## VoleFind module reference

```@autodocs
Modules = [Vole.VoleFind]
```
