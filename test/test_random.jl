# test_random.jl — Property-based randomized tests.
#
# Port of the Vole GAP package's randomized test suite in tst/*.tst.
# Each test runs N_TRIALS random instances and compares Vole.jl against
# GAP's built-in functions (Stabilizer, Intersection, Normalizer, etc.).
#
# Tests ported from:
#   setsetstab.tst, settuplestab.tst  — OnSets/Tuples/SetsSets/SetsTuples stabilizers
#   multisetsetstab.tst               — Multiple simultaneous OnSetsSets constraints
#   intersect-rbase.tst               — Group intersection via GBCon refiners
#   settupletrans.tst                 — OnSetsTuples transport representative
#   canonical-set.tst                 — Canonical perm invariance (OnSets)
#   canonical-setset.tst              — Canonical perm invariance (OnSetsSets)
#   normaliser.tst                    — Normalizer for all transitive groups deg 2–6
#   two-closure.tst                   — Two-closure mathematical properties
#
# Also: OnPermuted stabilizer, transport, and canonical invariance.

using Random

# Fixed seed for reproducibility: a failing test can be rerun deterministically.
const RNG = Random.MersenneTwister(1)

const N_TRIALS = 500

# ─── Group database ───────────────────────────────────────────────────────────
# Precompute the number of named transitive and primitive groups for each
# degree so that _rand_group can draw from them cheaply.

const _NR_TRANSITIVE = Dict(
    n => Int(GAP.gap_to_julia(GAP.Globals.NrTransitiveGroups(n)))
    for n in 2:7)

const _NR_PRIMITIVE = Dict(
    n => try
             Int(GAP.gap_to_julia(GAP.Globals.NrPrimitiveGroups(n)))
         catch
             0
         end
    for n in 2:7)

# ─── Random data generators ───────────────────────────────────────────────────


"""
Random permutation group on degree n ∈ [2..max_deg], drawn from the named
transitive-group (4-in-5) or primitive-group (1-in-5) database.

This mirrors the strategy used by GAP's quickcheck package
(`IsPermGroup` generator in generators.g) and gives far more structural
variety than picking random generators from Sym(n), which almost always
yields Sym(n) or Alt(n) themselves.
"""
function _rand_group(; max_deg = 7)
    deg = rand(RNG, 2:max_deg)
    G = if rand(RNG, 1:5) == 1 && _NR_PRIMITIVE[deg] > 0
        GAP.Globals.PrimitiveGroup(deg, rand(RNG, 1:_NR_PRIMITIVE[deg]))
    else
        GAP.Globals.TransitiveGroup(deg, rand(RNG, 1:_NR_TRANSITIVE[deg]))
    end
    # Return a fresh Group from the same generators, stripping cached properties
    # (name, stored size, etc.) — same idiom as quickcheck's generators.g.
    GAP.Globals.Group(GAP.Globals.GeneratorsOfGroup(G))
end

"""Random sorted set of distinct positive integers in [1..maxe]."""
function _rand_set(; maxe = 7)
    k = rand(RNG, 0:maxe)
    k == 0 && return Int[]
    sort(unique(rand(RNG, 1:maxe, k)))
end

"""Random sorted list of sorted sets of positive integers."""
function _rand_set_of_sets(; maxo = 4, maxe = 6)
    sort(unique!([_rand_set(maxe = maxe) for _ in 1:rand(RNG, 0:maxo)]))
end

"""Random list of tuples (sorted lists) of positive integers."""
function _rand_set_of_tuples(; maxo = 4, maxe = 6)
    sort(unique!([_rand_set(maxe = maxe) for _ in 1:rand(RNG, 0:maxo)]))
end

"""Maximum element across one or more sets/set-of-sets."""
_maxpt(s::Vector{Int})          = isempty(s)  ? 0 : maximum(s)
_maxpt(ss::Vector{Vector{Int}}) = isempty(ss) ? 0 : maximum(_maxpt(s) for s in ss)
_domain(items...)               = max(2, maximum(_maxpt(x) for x in items))

@testset "Randomized" begin

# ─── Stabilizer vs GAP.Stabilizer ────────────────────────────────────────────

@testset "Stabilizer (OnSets) vs GAP" begin
    for _ in 1:N_TRIALS
        s    = _rand_set()
        n    = _domain(s)
        Sn   = GAP.Globals.SymmetricGroup(n)
        vole = find_group(stabilize(s, on_sets))
        gap  = GAP.Globals.Stabilizer(Sn, GAP.GapObj(s), GAP.Globals.OnSets)
        @test Bool(vole == gap)
    end
end

@testset "Stabilizer (OnTuples) vs GAP" begin
    for _ in 1:N_TRIALS
        s    = _rand_set()
        n    = _domain(s)
        Sn   = GAP.Globals.SymmetricGroup(n)
        vole = find_group(stabilize(s, on_tuples))
        gap  = GAP.Globals.Stabilizer(Sn, GAP.GapObj(s), GAP.Globals.OnTuples)
        @test Bool(vole == gap)
    end
end

@testset "Stabilizer (OnSetsSets) vs GAP" begin
    for _ in 1:N_TRIALS
        ss   = _rand_set_of_sets()
        isempty(ss) && continue  # GAP.Stabilizer can't handle empty set-of-sets
        n    = _domain(ss)
        Sn   = GAP.Globals.SymmetricGroup(n)
        vole = find_group(stabilize(ss, on_sets_sets))
        gap  = GAP.Globals.Stabilizer(Sn, GAP.GapObj(ss, true), GAP.Globals.OnSetsSets)
        @test Bool(vole == gap)
    end
end

@testset "Stabilizer (OnSetsTuples) vs GAP" begin
    for _ in 1:N_TRIALS
        st   = _rand_set_of_tuples()
        isempty(st) && continue  # GAP.Stabilizer can't handle empty set-of-tuples
        n    = _domain(st)
        Sn   = GAP.Globals.SymmetricGroup(n)
        vole = find_group(stabilize(st, on_sets_tuples))
        gap  = GAP.Globals.Stabilizer(Sn, GAP.GapObj(st, true), GAP.Globals.OnSetsTuples)
        @test Bool(vole == gap)
    end
end

# ─── Multiple simultaneous OnSetsSets constraints ─────────────────────────────

@testset "Multiple OnSetsSets constraints vs GAP" begin
    for _ in 1:N_TRIALS ÷ 2
        ss = [_rand_set_of_sets() for _ in 1:3]
        any(isempty, ss) && continue  # GAP.Stabilizer can't handle empty set-of-sets
        n  = _domain(ss...)
        Sn = GAP.Globals.SymmetricGroup(n)

        vole = find_group([stabilize(s, on_sets_sets) for s in ss]...)
        gap  = foldl(ss; init = Sn) do G_acc, s
            GAP.Globals.Stabilizer(G_acc, GAP.GapObj(s, true), GAP.Globals.OnSetsSets)
        end
        @test Bool(vole == gap)
    end
end

# ─── Group intersection via GBCon refiners ────────────────────────────────────

@testset "Group intersection (GBCon) vs GAP Intersection" begin
    for _ in 1:N_TRIALS
        G    = _rand_group()
        H    = _rand_group()
        vole = find_group(in_group(G), in_group(H))
        gap  = GAP.Globals.Intersection(G, H)
        @test Bool(vole == gap)
    end
end

# ─── OnSetsTuples transport representative ────────────────────────────────────
# Port of settupletrans.tst:
#   pick random p ∈ G, compute s2 = s^p, find a transporter, verify it maps s→s2.

@testset "OnSetsTuples transport representative" begin
    for _ in 1:N_TRIALS
        G       = _rand_group()
        s       = _rand_set_of_tuples()
        isempty(s) && continue  # nothing to transport
        p       = GAP.Globals.Random(G)
        s_gap   = GAP.GapObj(s, true)
        s2_gap  = GAP.Globals.OnSetsTuples(s_gap, p)
        s2      = [Vector{Int}(GAP.gap_to_julia(s2_gap[i])) for i in 1:length(s2_gap)]

        res = find_representative(
            transport(s, s2, on_sets_tuples),
            in_group_btkit(G))

        @test !isnothing(res)
        if !isnothing(res)
            @test Bool(GAP.Globals.OnSetsTuples(s_gap, res) == s2_gap)
        end
    end
end

# ─── Canonical perm invariance ────────────────────────────────────────────────
# Port of canonical-set.tst and canonical-setset.tst:
#   For a random p ∈ G, canonical_perm(G, s) and canonical_perm(G, s^p)
#   must map their respective objects to the SAME canonical image.
#
# Groups are drawn from the named transitive/primitive group database so
# that we exercise cyclic, dihedral, Frobenius, and other small structured
# groups — not just Sym(n) and Alt(n).

@testset "Canonical perm (OnSets) invariance under conjugation" begin
    for _ in 1:N_TRIALS
        G      = _rand_group()
        n      = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(G)))
        s      = _rand_set(maxe = n)
        p      = GAP.Globals.Random(G)
        s2_gap = GAP.Globals.OnSets(GAP.GapObj(s), p)
        s2     = sort(collect(Int, GAP.gap_to_julia(s2_gap)))

        c1 = canonical_perm(G, s,  on_sets)
        c2 = canonical_perm(G, s2, on_sets)

        @test Bool(c1 in G)
        @test Bool(c2 in G)
        @test Bool(GAP.Globals.OnSets(GAP.GapObj(s), c1) ==
                   GAP.Globals.OnSets(GAP.GapObj(s2), c2))
    end
end

@testset "Canonical perm (OnSetsSets) invariance under conjugation" begin
    for _ in 1:N_TRIALS
        G      = _rand_group()
        n      = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(G)))
        ss     = _rand_set_of_sets(maxe = n)
        isempty(ss) && continue
        p      = GAP.Globals.Random(G)
        ss_gap = GAP.GapObj(ss, true)
        ss2_gap = GAP.Globals.OnSetsSets(ss_gap, p)
        ss2    = sort([sort(collect(Int, GAP.gap_to_julia(ss2_gap[i])))
                       for i in 1:length(ss2_gap)])

        c1 = canonical_perm(G, ss,  on_sets_sets)
        c2 = canonical_perm(G, ss2, on_sets_sets)

        @test Bool(c1 in G)
        @test Bool(c2 in G)
        @test Bool(GAP.Globals.OnSetsSets(ss_gap, c1) ==
                   GAP.Globals.OnSetsSets(GAP.GapObj(ss2, true), c2))
    end
end

# ─── Normalizer for all transitive groups of degree 2–6 ──────────────────────
# Port of normaliser.tst:
#   for all transitive groups H of degree n, Vole.normalizer(Sym(n), H)
#   must equal GAP's Normalizer(Sym(n), H).

@testset "Normalizer (all transitive groups, deg 2–6) vs GAP" begin
    for n in 2:6
        nr = Int(GAP.gap_to_julia(GAP.Globals.NrTransitiveGroups(n)))
        Sn = GAP.Globals.SymmetricGroup(n)
        for j in 1:nr
            H    = GAP.Globals.TransitiveGroup(n, j)
            vole = normalizer(Sn, H)
            gap  = GAP.Globals.Normalizer(Sn, H)
            @test Bool(vole == gap)
        end
    end
end

# ─── Two-closure mathematical properties ─────────────────────────────────────
# Port of two-closure.tst:
#   - G ≤ two_closure(G) always
#   - two_closure(two_closure(G)) == two_closure(G)  (idempotency)
#   - two_closure(Sym(n)) == Sym(n)  (Sym is 2-transitive)
#   - two_closure(Alt(n)) == Sym(n) for n ≥ 4  (Alt is 2-transitive for n ≥ 4)

@testset "Two-closure: G ≤ two_closure(G)" begin
    for _ in 1:N_TRIALS ÷ 2
        G  = _rand_group()
        tc = two_closure(G)
        @test Bool(GAP.Globals.IsSubgroup(tc, G))
    end
end

@testset "Two-closure: idempotency" begin
    for _ in 1:N_TRIALS ÷ 5
        G   = _rand_group()
        tc  = two_closure(G)
        tc2 = two_closure(tc)
        @test Bool(tc == tc2)
    end
end

@testset "Two-closure: 2-transitive groups → Sym(n)" begin
    for n in 3:6
        Sn = GAP.Globals.SymmetricGroup(n)
        @test Bool(two_closure(Sn) == Sn)
    end
    # Alt(n) is 2-transitive for n ≥ 4
    for n in 4:6
        An = GAP.Globals.AlternatingGroup(n)
        Sn = GAP.Globals.SymmetricGroup(n)
        @test Bool(two_closure(An) == Sn)
    end
end

# ─── OnPermuted stabilizer, transport, canonical ──────────────────────────────
# For Permuted(list, perm) the permutation acts on the INDICES 1..length(list),
# so list must have exactly LargestMovedPoint(G) elements for GAP compatibility.

"""Random list of `n` integers with values drawn from `1..maxval`."""
_rand_perm_list(n; maxval = 3) = rand(RNG, 1:maxval, n)

@testset "Stabilizer (OnPermuted) vs GAP" begin
    for _ in 1:N_TRIALS
        G    = _rand_group()
        n    = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(G)))
        list = _rand_perm_list(n)
        vole = stabilizer(G, list, on_permuted)
        gap  = GAP.Globals.Stabilizer(G, GAP.GapObj(list), GAP.Globals.Permuted)
        @test Bool(vole == gap)
    end
end

@testset "OnPermuted transport representative" begin
    for _ in 1:N_TRIALS
        G         = _rand_group()
        n         = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(G)))
        list      = _rand_perm_list(n)
        p         = GAP.Globals.Random(G)
        list_gap  = GAP.GapObj(list)
        list2_gap = GAP.Globals.Permuted(list_gap, p)
        list2     = Vector{Int}(GAP.gap_to_julia(list2_gap))

        res = find_representative(transport(list, list2, on_permuted), in_group(G))

        @test !isnothing(res)
        if !isnothing(res)
            @test Bool(GAP.Globals.Permuted(list_gap, res) == list2_gap)
        end
    end
end

@testset "Canonical perm (OnPermuted) invariance under conjugation" begin
    for _ in 1:N_TRIALS
        G         = _rand_group()
        n         = Int(GAP.gap_to_julia(GAP.Globals.LargestMovedPoint(G)))
        list      = _rand_perm_list(n)
        p         = GAP.Globals.Random(G)
        list_gap  = GAP.GapObj(list)
        list2_gap = GAP.Globals.Permuted(list_gap, p)
        list2     = Vector{Int}(GAP.gap_to_julia(list2_gap))

        c1 = canonical_perm(G, list,  on_permuted)
        c2 = canonical_perm(G, list2, on_permuted)

        @test Bool(c1 in G)
        @test Bool(c2 in G)
        @test Bool(GAP.Globals.Permuted(list_gap, c1) ==
                   GAP.Globals.Permuted(list2_gap, c2))
    end
end

end # @testset "Randomized"
