# VoleRefiner.jl — Julia constructors for low-level Vole refiner objects.
# Each function returns a Julia AbstractRefiner struct.

"""
    VoleRefiner

Julia constructors for low-level Vole refiners.
Each function returns a Julia `AbstractRefiner` that can be passed to
`VoleFind.group`, `VoleFind.representative`, etc.
"""
module VoleRefiner

using ..Vole: InSymmetricGrpRefiner, SetTransporterRefiner, SetStabRefiner,
              TupleTransporterRefiner, TupleStabRefiner,
              SetSetTransporterRefiner, SetSetStabRefiner,
              SetTupleTransporterRefiner, SetTupleStabRefiner,
              DigraphTransporterRefiner, DigraphStabRefiner,
              Digraph, digraph_from_adj,
              _to_int_vec, _to_int_vec_vec, _to_digraph,
              RefinerConstraint

# ─── Symmetric group ─────────────────────────────────────────────────────────

"""
    in_symmetric_group(s) → AbstractRefiner

Refiner for `Sym(s)` where `s` is a set or an integer k (meaning `1:k`).
"""
function in_symmetric_group(s)
    v = s isa Integer ? collect(1:Int(s)) : sort(_to_int_vec(s))
    InSymmetricGrpRefiner(v)
end
function in_symmetric_group(k::Integer)
    InSymmetricGrpRefiner(collect(1:Int(k)))
end
InSymmetricGroup = in_symmetric_group

# ─── Set stabilizer / transporter ─────────────────────────────────────────────

"""
    set_stab(s) → AbstractRefiner

Refiner for the set-stabilizer of `s` under `OnSets`.
"""
function set_stab(s)
    SetStabRefiner(sort(_to_int_vec(s)))
end
SetStab = set_stab

"""
    set_transporter(s, t) → AbstractRefiner

Refiner for permutations mapping set `s` to set `t` under `OnSets`.
"""
function set_transporter(s, t)
    SetTransporterRefiner(sort(_to_int_vec(s)), sort(_to_int_vec(t)))
end
SetTransporter = set_transporter

# ─── Tuple stabilizer / transporter ──────────────────────────────────────────

"""
    tuple_stab(t) → AbstractRefiner

Refiner for the pointwise stabilizer of tuple `t` under `OnTuples`.
"""
function tuple_stab(t)
    TupleStabRefiner(_to_int_vec(t))
end
TupleStab = tuple_stab

"""
    tuple_transporter(s, t) → AbstractRefiner

Refiner for permutations mapping tuple `s` to `t` under `OnTuples`.
"""
function tuple_transporter(s, t)
    TupleTransporterRefiner(_to_int_vec(s), _to_int_vec(t))
end
TupleTransporter = tuple_transporter

# ─── Set-of-sets stabilizer / transporter ────────────────────────────────────

"""
    set_set_stab(s) → AbstractRefiner

Refiner for the stabilizer of set-of-sets `s` under `OnSetsSets`.
"""
function set_set_stab(s)
    SetSetStabRefiner(_to_int_vec_vec(s))
end
SetSetStab = set_set_stab

"""
    set_set_transporter(s, t) → AbstractRefiner

Refiner for permutations mapping `s` to `t` under `OnSetsSets`.
"""
function set_set_transporter(s, t)
    SetSetTransporterRefiner(_to_int_vec_vec(s), _to_int_vec_vec(t))
end
SetSetTransporter = set_set_transporter

# ─── Set-of-tuples stabilizer / transporter ───────────────────────────────────

"""
    set_tuple_stab(s) → AbstractRefiner

Refiner for the stabilizer of set-of-tuples `s` under `OnSetsTuples`.
"""
function set_tuple_stab(s)
    SetTupleStabRefiner(_to_int_vec_vec(s))
end
SetTupleStab = set_tuple_stab

"""
    set_tuple_transporter(s, t) → AbstractRefiner

Refiner for permutations mapping `s` to `t` under `OnSetsTuples`.
"""
function set_tuple_transporter(s, t)
    SetTupleTransporterRefiner(_to_int_vec_vec(s), _to_int_vec_vec(t))
end
SetTupleTransporter = set_tuple_transporter

# ─── Digraph stabilizer / transporter ────────────────────────────────────────

"""
    digraph_stab(D) → AbstractRefiner

Refiner for the automorphism group of digraph `D`.
`D` can be a `Digraph` or a vector of adjacency lists.
"""
function digraph_stab(D)
    DigraphStabRefiner(_to_digraph(D))
end
DigraphStab = digraph_stab

"""
    digraph_transporter(D1, D2) → AbstractRefiner

Refiner for permutations mapping digraph `D1` to `D2`.
"""
function digraph_transporter(D1, D2)
    DigraphTransporterRefiner(_to_digraph(D1), _to_digraph(D2))
end
DigraphTransporter = digraph_transporter

end # module VoleRefiner
