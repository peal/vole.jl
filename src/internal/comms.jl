# Vole.jl: Communication layer — manages the Rust subprocess and JSON protocol.
# Ported from gap/internal/comms.gi

"""
    _launch_vole() -> Base.Process

Launch the Vole Rust binary as a subprocess with stdin/stdout pipes.
"""
function _launch_vole()
    binary = _find_vole_binary()
    if isnothing(binary)
        cargo = Sys.which("cargo")
        if isnothing(cargo)
            error("Vole binary not found and 'cargo' is not installed. " *
                  "Run `using Pkg; Pkg.build(\"Vole\")` to build the Rust backend.")
        end
        cmd = Cmd(`$(cargo) run --release -q --bin vole -- --quiet`,
                  dir=_rust_dir())
    else
        cmd = `$binary --quiet`
    end

    # Open process with bidirectional pipe
    open(cmd, read=true, write=true)
end

# -------------------------------------------------------------------------
# JSON protocol handler
# Ported from _Vole.ExecuteVole in gap/internal/comms.gi
# -------------------------------------------------------------------------

"""
    _execute_vole(obj::Dict, gap_refiners::Vector, canonical_group) -> Dict

Run the Vole Rust engine with the given problem dict. Handles the callback
protocol: canonicalmin, refiner, stringGapRef, dropGapRef.

Returns the raw result dict from Rust.
"""
function _execute_vole(obj::Dict, gap_refiners::Vector, canonical_group)
    proc = _launch_vole()

    saved_vals = Dict{Int, Any}()  # cache for GapRef objects

    try
        # Send the problem
        println(proc.in, JSON3.write(obj))
        flush(proc.in)

        while true
            line = readline(proc.out)
            if isempty(line)
                error("Vole: no return value from subprocess (process crashed?)")
            end

            msg = JSON3.read(line)

            msg_type = msg[1]

            if msg_type == "end"
                # Protocol complete — send goodbye and collect result
                println(proc.in, "goodbye")
                flush(proc.in)
                close(proc.in)
                wait(proc)
                return Dict(pairs(msg[2]))

            elseif msg_type == "error"
                close(proc.in)
                wait(proc)
                error("Fatal error in Vole Rust backend: $(msg[2])")

            elseif msg_type == "canonicalmin"
                # Rust asks for minimal image of partition under canonical group
                partition = [Int(x) for x in msg[2]]
                if isnothing(canonical_group)
                    # Identity response: send partition unchanged (0-indexed)
                    response = collect(0:length(partition)-1)
                else
                    response = _gap_canonical_min(canonical_group, partition)
                end
                println(proc.in, JSON3.write(response))
                flush(proc.in)

            elseif msg_type == "refiner"
                # GAP refiner callback
                gap_id = Int(msg[2])
                op_type = String(msg[3])
                args = length(msg) > 3 ? collect(msg[4:end]) : []

                refiner = (gap_id >= 1 && gap_id <= length(gap_refiners)) ?
                          gap_refiners[gap_id] : nothing

                response = _handle_refiner_callback(saved_vals, refiner, op_type, args)
                println(proc.in, JSON3.write(response))
                flush(proc.in)

            elseif msg_type == "stringGapRef"
                ref_id = Int(msg[2]["id"])
                obj_cached = get(saved_vals, ref_id, nothing)
                println(proc.in, "\"$(string(obj_cached))\"")
                flush(proc.in)

            elseif msg_type == "dropGapRef"
                ref_id = Int(msg[2]["id"])
                delete!(saved_vals, ref_id)
                println(proc.in, "[]")
                flush(proc.in)

            else
                close(proc.in)
                wait(proc)
                error("Vole: unknown message type '$msg_type'")
            end
        end

    catch e
        try; close(proc.in); catch; end
        try; kill(proc); catch; end
        rethrow(e)
    end
end

"""
    _gap_canonical_min(group, partition_0indexed) -> Vector{Int}

Compute the minimal image of a partition under the canonical group using GAP.
Partition is 0-indexed; result is 0-indexed.
Ported from the canonicalmin handler in gap/internal/comms.gi.
"""
function _gap_canonical_min(group, partition_0indexed::AbstractVector{Int})
    # Convert to 1-indexed for GAP
    gap_partition = GAP.GapObj([x + 1 for x in partition_0indexed])
    result = GAP.Globals.StabTreeStabilizer(group, gap_partition)
    minimage = result.minimage
    # Convert back to 0-indexed
    [Int(x) - 1 for x in minimage]
end

"""
    _handle_refiner_callback(saved_vals, refiner, op_type, args) -> Any

Handle a GAP refiner callback message from the Rust engine.
For v1 (subprocess bridge), this provides stub responses for built-in operations
and can be extended for full GAP.jl callback integration (Phase 3).
"""
function _handle_refiner_callback(saved_vals, refiner, op_type::String, args)
    # If no refiner is found, return empty/true defaults
    if isnothing(refiner)
        return op_type in ("name",) ? "UnknownRefiner" :
               op_type in ("is_group", "check", "solutionFound", "save_state", "restore_state") ? true : []
    end

    # For _GapGroupRefiner, we could call back into GAP.jl
    # For now, provide conservative defaults (v1 stub)
    if op_type == "name"
        return "GapRefiner"
    elseif op_type == "is_group"
        return refiner.is_group_constraint
    elseif op_type == "check"
        return true  # Accept all (conservative: may be unsound for some constraints)
    elseif op_type in ("solutionFound", "save_state", "restore_state")
        return true
    else
        # begin, fixed, changed, rBaseFinished: return empty filter list
        return []
    end
end

# -------------------------------------------------------------------------
# Main solver
# Ported from _Vole.Solve in gap/internal/comms.gi
# -------------------------------------------------------------------------

"""
    _solve(points, find_single, find_coset, find_canonical, constraints, canonical_group, root_search)

Core Vole search. Builds the JSON problem, runs the Rust engine, parses results.
Returns a named tuple with fields appropriate to the search type.
"""
function _solve(points::Int, find_single::Bool, find_coset::Bool, find_canonical::Bool,
                constraints::AbstractVector, canonical_group, root_search::Bool)

    # Minimum search space
    points = max(2, points)

    # For canonical problems, prepend a group refiner for the canonical group
    if find_canonical && !isnothing(canonical_group)
        if Bool(GAP.Globals.IsNaturalSymmetricGroup(canonical_group))
            pts = sort([Int(x) for x in GAP.Globals.MovedPoints(canonical_group)])
            grp_refiner = VoleRefiner.in_symmetric_group(pts)
        else
            # GAP-based refiner for the canonical group
            lmp = Int(GAP.Globals.LargestMovedPoint(canonical_group))
            grp_refiner = _GapGroupRefiner(canonical_group,
                Dict{String,Any}("GapRefiner" => Dict{String,Any}("gap_id" => 0)),
                lmp, lmp, true)
        end
        constraints = vcat([grp_refiner], collect(constraints))
    end

    # Assign gap_ids to GAP refiners and build JSON constraint list
    gap_refiners = Vector{Any}(nothing, length(constraints))
    json_constraints = Vector{Any}()
    gap_refiner_count = 0

    for (i, c) in enumerate(constraints)
        if c isa _GapGroupRefiner
            gap_refiner_count += 1
            gap_id = gap_refiner_count
            gap_refiners[i] = c
            push!(json_constraints, Dict("GapRefiner" => Dict("gap_id" => gap_id)))
        elseif c isa _VoleRefiner
            push!(json_constraints, c.con)
        else
            error("Unexpected constraint type: $(typeof(c))")
        end
    end

    # Build problem dict
    problem = Dict{String,Any}(
        "config" => Dict{String,Any}(
            "points"         => points,
            "find_coset"     => find_coset,
            "find_canonical" => find_canonical,
            "root_search"    => root_search,
            "search_config"  => Dict{String,Any}(
                "full_graph_refine" => false,
                "find_single"       => find_single,
            ),
        ),
        "constraints" => json_constraints,
    )

    raw = _execute_vole(problem, gap_refiners, canonical_group)

    sols_raw = raw["sols"]

    if find_single
        sol_perm = isempty(sols_raw) ? nothing : _perm_list_to_gap(sols_raw[1])
        return (raw=raw, sol=sol_perm, sols=[])
    end

    # Parse group/coset result
    sol_perms_gap = [_perm_list_to_gap(s) for s in sols_raw]

    if isempty(sol_perms_gap)
        cosetrep = nothing
        gen_perms = GAP.GapObj[]
    else
        cosetrep_gap = sol_perms_gap[1]
        if find_coset
            cosetrep = cosetrep_gap
            inv_cosetrep = GAP.Globals.Inverse(cosetrep_gap)
            gen_perms = [GAP.Globals.:*(g, inv_cosetrep) for g in sol_perms_gap[2:end]]
        else
            cosetrep = nothing
            gen_perms = sol_perms_gap[2:end]
        end
    end

    # Build GAP group
    identity = GAP.Globals.One(GAP.Globals.SymmetricGroup(points))
    if isempty(gen_perms)
        gap_group = GAP.Globals.Group(identity)
    else
        gap_group = GAP.Globals.Group(GAP.GapObj(gen_perms), identity)
    end

    # Install stabilizer chain from rbase_branches if available
    rbase = get(raw, "rbase_branches", nothing)
    if !isnothing(rbase) && !isempty(rbase)
        gap_branches = GAP.GapObj([Int(x) for x in rbase])
        gap_gens_obj = GAP.GapObj(gen_perms)
        sc = GAP.Globals.StabChainBaseStrongGenerators(gap_branches, gap_gens_obj, identity)
        GAP.Globals.ReduceStabChain(sc)
        GAP.Globals.SetStabChainMutable(gap_group, sc)
    end

    # Parse canonical permutation if present
    can_raw = get(raw, "canonical", nothing)
    canonical = (!isnothing(can_raw) && !isempty(can_raw)) ?
                _perm_list_to_gap(can_raw) : nothing

    return (
        raw=raw,
        group=gap_group,
        cosetrep=cosetrep,
        sols=sol_perms_gap,
        canonical=canonical,
    )
end

# Convenience wrappers
_group_solve(points, constraints) =
    _solve(points, false, false, false, collect(constraints), nothing, false)

_coset_solve(points, constraints) =
    _solve(points, false, true, false, collect(constraints), nothing, false)

_coset_single_solve(points, constraints) =
    _solve(points, true, true, false, collect(constraints), nothing, false)

_canonical_solve(points, group, constraints) =
    _solve(points, false, false, true, collect(constraints), group, false)

_root_solve(points, constraints) =
    _solve(points, false, false, false, collect(constraints), nothing, true)
