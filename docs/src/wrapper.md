# Wrapper Functions

The wrapper functions provide a high-level interface to Vole.jl that mirrors
familiar GAP operations such as `Stabilizer`, `Normalizer`, and `Intersection`.
They are the recommended starting point for most users.

All wrapper functions are exported directly from the `Vole` module.

## Concept

Each wrapper function is a thin layer around the native interface
([Native Interface (VoleFind)](@ref)). For example, `stabilizer(G, obj, action)`
is equivalent to calling `find_group(in_group(G), stabilize(obj, action))`.

Wrapper functions are convenient for individual computations. When solving
problems that combine multiple conditions (e.g. the intersection of a stabilizer
and a normalizer), consider using the [Native Interface (VoleFind)](@ref)
directly — it solves all conditions in a single search, which is typically
more efficient.

## Supported actions

The following actions are accepted wherever a wrapper function takes an `action`
argument (default: `on_points`):

| Singleton        | Acts on                       |
|------------------|-------------------------------|
| `on_points`      | individual points             |
| `on_sets`        | sets of points                |
| `on_tuples`      | ordered tuples of points      |
| `on_sets_sets`   | sets of sets                  |
| `on_sets_tuples` | sets of tuples                |
| `on_digraphs`    | digraphs (vertex relabelling) |
| `on_permuted`    | lists (index permutation)     |

## `CanonicalForm`

`canonical_form` returns a `CanonicalForm` struct bundling three results from
a single search:

| Field        | Meaning                                         |
|--------------|-------------------------------------------------|
| `.perm`      | canonical permutation ``g`` such that ``obj^g`` is canonical |
| `.image`     | the canonical image ``obj^g``                   |
| `.aut_group` | the automorphism group (setwise stabilizer of `obj` in `G`) |

```julia
cf = canonical_form(G, obj, action)
cf.perm       # canonical permutation
cf.image      # canonical image
cf.aut_group  # stabilizer of obj in G
```

## `intersect`

`intersect` extends `Base.intersect` for GAP permutation groups and cosets.
Any number of arguments may be given:

```julia
intersect(G, H)          # intersection of two groups
intersect(G, H, K)       # intersection of three groups
intersect([G, H, K])     # same, from a vector
```

```@autodocs
Modules = [Vole]
Filter = t -> t in [
    Vole.stabilizer, Vole.normalizer, Vole.centralizer,
    Vole.intersect, Vole.is_conjugate, Vole.representative_action,
    Vole.two_closure, Vole.canonical_perm, Vole.canonical_image,
    Vole.canonical_form, Vole.CanonicalForm,
    Vole.automorphism_group, Vole.canonical_digraph,
    Vole.digraph_canonical_labelling, Vole.isomorphism_digraphs,
    Vole.is_isomorphic_digraph,
]
```
