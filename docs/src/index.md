# Vole.jl

**Vole.jl** is a Julia package implementing backtrack search algorithms in finite
permutation groups, based on the [Vole GAP package](https://github.com/peal/vole).

It solves problems including:
- Subgroup intersection and coset intersection
- Normaliser and centraliser computation
- Graph isomorphism and automorphism groups
- Canonical images under group actions

## Architecture

Vole.jl uses a Rust engine for the core backtrack search, communicating via
JSON over stdin/stdout. The Julia layer provides:
- A clean Julia API with keyword arguments and Julia-idiomatic types
- Integration with [GAP.jl](https://github.com/oscar-system/GAP.jl) for
  permutation group objects
- The same algorithms as the GAP Vole package

## Quick Start

```julia
using Vole, GAP

# Find the stabilizer of a set in a symmetric group
S5 = GAP.Globals.SymmetricGroup(5)
G = Vole.stabilizer(S5, GAP.GapObj([1, 2, 3]); action=:on_sets)
# => Group of order 12

# Find the automorphism group of a digraph
D = GAP.Globals.CycleDigraph(5)
Aut = Vole.automorphism_group(D)
# => Group of order 5

# Find a canonical labelling
p = Vole.canonical_perm(S5, GAP.GapObj([2, 4]); action=:on_sets)
```

## References

- Jefferson, Pfeiffer, Waldecker, Wilson (2021).
  *Permutation group algorithms based on directed graphs*.

```@index
```

```@autodocs
Modules = [Vole]
```
