# Wrapper Functions

High-level wrappers providing familiar interfaces for common search problems.
All functions are exported directly from the `Vole` module.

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
