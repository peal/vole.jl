# Tutorial

This chapter introduces Vole.jl through worked examples. We recommend reading
this before the reference chapters.

```julia
using Vole, GAP
```

## Wrapper functions: familiar operations

The quickest way to use Vole.jl is through the **wrapper functions**, which
mirror the corresponding GAP operations. All are exported directly from `Vole`.

### Stabilizers

`stabilizer(G, obj, action)` computes the setwise stabilizer of `obj` in `G`.

```julia
S5 = GAP.Globals.SymmetricGroup(5)

# Setwise stabilizer of {1,2,3} in S5: permutations fixing {1,2,3} as a set
stabilizer(S5, [1, 2, 3], on_sets)          # => group of order 12

# Pointwise stabilizer of the tuple (1,2): same as Stabilizer(Stabilizer(S5,1),2)
stabilizer(S5, [1, 2], on_tuples)           # => group of order 6

# Setwise stabilizer of a set-of-sets
stabilizer(S5, [[1,2],[3,4]], on_sets_sets)  # => group of order 4
```

### Normalizers and centralizers

```julia
A5 = GAP.Globals.AlternatingGroup(5)
normalizer(S5, A5)                           # => S5 (S5 normalizes A5)

g = GAP.Globals.PermList(GAP.GapObj([2,3,1,4,5]))
centralizer(S5, g)                           # => cyclic group of order 3
```

### Intersection

`intersect` extends `Base.intersect` for GAP permutation groups and cosets.
Any number of groups or right cosets may be given.

```julia
intersect(S5, A5)                            # => A5 (order 60)
intersect(S5, S5)                            # => S5 (order 120)
```

### Graph automorphisms and isomorphism

```julia
D5 = GAP.Globals.CycleDigraph(5)
automorphism_group(D5)                       # => cyclic group of order 5
digraph_canonical_labelling(D5)              # => a GAP permutation

D4 = GAP.Globals.CycleDigraph(4)
is_isomorphic_digraph(D5, D4)               # => false
```

### Canonical images

For any object and action, Vole.jl can compute a **canonical form**: a
unique representative of the orbit under `G`, together with the permutation
that maps the object to it and the automorphism group (stabilizer).

```julia
S6 = GAP.Globals.SymmetricGroup(6)
s  = [1, 2, 3, 4, 5, 6]
t  = [2, 4, 6, 8, 10, 12]

# canonical_image: find the lexicographically minimal representative in the S6-orbit
canonical_image(S6, s, on_sets)              # => some canonical set

# canonical_perm: the permutation mapping s to its canonical image
p = canonical_perm(S6, s, on_sets)          # => a GAP permutation
GAP.Globals.OnSets(GAP.GapObj(s), p)        # => the canonical image

# canonical_form: all three results at once
cf = canonical_form(S6, s, on_sets)
cf.perm       # canonical permutation
cf.image      # canonical image
cf.aut_group  # automorphism group of s in S6 = stabilizer of s in S6
```

Two objects in the same `G`-orbit have the same canonical image:

```julia
# Check whether s and t are in the same S6-orbit under on_sets
canonical_image(S6, s, on_sets) == canonical_image(S6, t, on_sets)  # true/false
```

To map `s` to `t` (if they are in the same orbit):

```julia
ps = canonical_perm(S6, s, on_sets)
pt = canonical_perm(S6, t, on_sets)
mapping = ps * GAP.Globals.Inverse(pt)   # maps s to t
```

## Native interface: one-shot multi-constraint search

The **native interface** (`find_group`, `find_representative`, `find_coset`, or
directly via `VoleFind`) is the real power of Vole.jl. It solves a problem
defined by *multiple simultaneous constraints* in a **single backtrack search**,
rather than in several sequential searches.

### The motivating example

Suppose we want to compute
``\operatorname{Stab}_{M_{12}}(\{1,2,4,5\},\text{OnSets}) \cap N_G(H)``
where

```julia
M12 = GAP.Globals.MathieuGroup(12)
S   = [1, 2, 4, 5]
G   = GAP.Globals.Group(GAP.GapObj([
    GAP.Globals.PermList(GAP.GapObj([8,3,10,1,6,11,2,7,4,9,12,5])),
    GAP.Globals.PermList(GAP.GapObj([1,2,11,12,5,6,7,8,9,10,3,4])),
]))
H   = GAP.Globals.Group(GAP.GapObj([
    GAP.Globals.PermList(GAP.GapObj([2,3,4,9,10,5,12,1,6,11,8,7])),
    GAP.Globals.PermList(GAP.GapObj([1,5,9,6,12,8,7,6,10,3,2,11])),
]))
```

### The sequential approach (wrapper functions)

One approach: compute each piece separately and intersect.

```julia
stab  = stabilizer(M12, S, on_sets)    # Stab in M12
norm  = normalizer(G, H)               # Normalizer of H in G
result = intersect(stab, norm)
```

This works, but runs **three** separate backtrack searches, each unaware of
the others. The order chosen may also matter for performance.

### The one-shot approach (native interface)

With `find_group`, all constraints are solved in a **single search**:

```julia
result = find_group(
    in_group(M12),
    stabilize(S, on_sets),
    in_group(G),
    normalize(H),
)
```

The constraints here are:
- `in_group(M12)` — the permutation must be in ``M_{12}``
- `stabilize(S, on_sets)` — it must fix the set ``S = \{1,2,4,5\}``
- `in_group(G)` — it must also be in ``G``
- `normalize(H)` — it must normalize ``H``

Vole.jl combines all four constraints into one search, which is generally
more efficient than three sequential searches.

### Canonical search

`VoleFind.canonical` finds both the canonical permutation *and* the
automorphism group in one search:

```julia
result = VoleFind.canonical(S5, stabilize([2, 4], on_sets))
result.canonical   # the canonical permutation
result.group       # automorphism group = Stab_{S5}({2,4})
```

This is what `canonical_form` uses internally.

## Constraints reference

Constraints are the building blocks of a search. They are exported directly
from `Vole` (no `Constraint.` prefix needed):

| Constraint | Meaning |
|---|---|
| `stabilize(obj, action)` | `obj^g = obj` (group version) |
| `transport(src, tgt, action)` | `src^g = tgt` (coset version) |
| `in_group(G)` | `g ∈ G` |
| `in_coset(C)` | `g ∈ C` (right coset) |
| `normalize(H)` | `g` normalizes `H` |
| `centralize(x)` | `g` centralizes `x` |
| `moved_points(pts)` | `g ∈ Sym(pts)` |
| `largest_moved_point(k)` | `g` moves no point `> k` |
| `is_even()` | `g` is an even permutation |
| `is_odd()` | `g` is an odd permutation |
| `none()` | always fails (no solution) |

`stabilize` and `transport` support all actions: `on_points`, `on_sets`,
`on_tuples`, `on_sets_sets`, `on_sets_tuples`, `on_digraphs`, `on_permuted`.

### Combining constraints

Any number of constraints may be passed to `find_group`, `find_representative`,
or `find_coset`. The search finds permutations satisfying **all** of them
simultaneously.

```julia
# Even permutations in S5 that fix the set {1,2,3}
find_group(
    in_group(S5),
    stabilize([1,2,3], on_sets),
    is_even(),
)
```

## The `on_permuted` action

`on_permuted` corresponds to GAP's `Permuted` action: `Permuted(list, perm)`
produces a new list where `new[i^perm] = list[i]`, i.e. the permutation acts
on the **indices**.

Internally, it groups the indices by their value and creates one set-stabilizer
constraint per distinct value — so searching for permutations that fix a list
under `Permuted` is equivalent to finding permutations that fix each
index-set setwise.

```julia
# Stabilizer of the list [1,2,1] in S3 under Permuted
S3 = GAP.Globals.SymmetricGroup(3)
stabilizer(S3, [1, 2, 1], on_permuted)    # => group of order 2: {e, (1 3)}

# Find a permutation mapping [1,2,1] to [1,1,2]
find_representative(
    transport([1, 2, 1], [1, 1, 2], on_permuted),
    in_group(S3),
)    # => (2 3)
```
