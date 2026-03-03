# Refiners

!!! note "Expert use"
    Refiners are the low-level primitives underlying Vole.jl's backtrack search
    engine. Most users should use [Constraints](@ref) instead, which are
    automatically converted to appropriate refiners.

A **refiner** is a Julia object that implements a specific strategy for pruning
the search tree. Constraints (from the `Constraint` module) are automatically
converted to one or more refiners when a search is built. Expert users can
supply refiners directly alongside or instead of constraints.

The `VoleRefiner` module exposes the refiner constructors. The available refiners
correspond directly to the internal engine types; their behaviour and signatures
may change between versions.

```@autodocs
Modules = [Vole.VoleRefiner]
```
