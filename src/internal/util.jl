# Vole.jl: Internal utility functions
# Ported from gap/internal/util.g

"""
    _find_vole_binary() -> Union{String, Nothing}

Locate the compiled Vole Rust binary.
"""
function _find_vole_binary()
    pkg_dir = joinpath(@__DIR__, "..", "..")
    release_dir = joinpath(pkg_dir, "rust", "target", "release")
    exe_name = Sys.iswindows() ? "vole.exe" : "vole"
    candidate = joinpath(release_dir, exe_name)
    isfile(candidate) ? candidate : nothing
end

"""
    _rust_dir() -> String

Return the path to the Rust source directory.
"""
function _rust_dir()
    joinpath(@__DIR__, "..", "..", "rust")
end

# -------------------------------------------------------------------------
# Permutation helpers
# -------------------------------------------------------------------------

"""
    _perm_list_to_gap(perm_0indexed::AbstractVector) -> GAP.GapObj

Convert a 0-indexed permutation list (from Rust) to a GAP permutation object.
"""
function _perm_list_to_gap(perm_0indexed::AbstractVector)
    lst = GAP.GapObj([Int(x) + 1 for x in perm_0indexed])
    GAP.Globals.PermList(lst)
end

"""
    _gap_perm_to_list(p::GAP.GapObj, n::Int) -> Vector{Int}

Convert a GAP permutation to a 1-indexed Julia vector of length n.
"""
function _gap_perm_to_list(p, n::Int)
    [Int(GAP.Globals.OnPoints(i, p)) for i in 1:n]
end

"""
    _gap_perm_to_0indexed(p::GAP.GapObj, n::Int) -> Vector{Int}

Convert a GAP permutation to a 0-indexed Julia vector of length n (for Rust).
"""
function _gap_perm_to_0indexed(p, n::Int)
    [Int(GAP.Globals.OnPoints(i, p)) - 1 for i in 1:n]
end

# -------------------------------------------------------------------------
# Bounds computation
# Ported from _Vole.getBounds in gap/internal/util.g
# -------------------------------------------------------------------------

"""
    _get_bounds(constraints, initial_max, allow_max_inf) -> NamedTuple

Compute the search domain size from a list of constraints.
`initial_max` is `nothing` for infinity, or an Int.
Returns `(min=k, max=m)` where `m` may be `nothing` (infinity).
"""
function _get_bounds(constraints::AbstractVector, initial_max, allow_max_inf::Bool)
    if !isnothing(initial_max)
        min_bound = Int(initial_max)
        max_bound = Int(initial_max)
    else
        min_bound = 1
        max_bound = nothing  # infinity
    end

    for c in constraints
        this_min = 1
        this_max = nothing  # infinity

        if c isa _AnyRefiner
            this_min = _refiner_lrp(c)
            this_max = _refiner_lmp(c)
        elseif c isa GAP.GapObj && Bool(GAP.Globals.IsPermGroup(c))
            lmp = Int(GAP.Globals.LargestMovedPoint(c))
            this_min = lmp
            this_max = lmp
        end

        min_bound = max(min_bound, this_min)
        if !isnothing(this_max)
            max_bound = isnothing(max_bound) ? this_max : min(max_bound, this_max)
        end
    end

    # Ensure max >= min
    if !isnothing(max_bound)
        max_bound = max(min_bound, max_bound)
    end

    if isnothing(max_bound) && !allow_max_inf
        error("Vole is unable to deduce an upper bound for the number of points " *
              "on which the search is defined. " *
              "Please include a containing group, or a constraint of the form " *
              "Constraint.largest_moved_point(k) or Constraint.moved_points(pts).")
    end

    return (min=min_bound, max=max_bound)
end

# -------------------------------------------------------------------------
# Constraint processing
# Ported from ProcessConstraints in gap/interface.gi
# -------------------------------------------------------------------------

"""
    _process_constraints(args) -> NamedTuple

Process a heterogeneous list of constraint arguments into a list of refiners.
Accepts: _VoleRefiner, _GapGroupRefiner, Constraint.VoleConstraint,
         GAP PermGroups (as InGroup), GAP RightCosets (as InCoset),
         Integers (as LargestMovedPoint), nothing (as None).
Returns `(refiners, is_group, is_known_empty)`.
"""
function _process_constraints(args)
    refiners = _AnyRefiner[]
    is_group = true
    is_known_empty = false

    for arg in args
        if arg isa _VoleRefiner
            push!(refiners, arg)
            is_group = is_group && arg.is_group_constraint

        elseif arg isa _GapGroupRefiner
            push!(refiners, arg)
            is_group = is_group && arg.is_group_constraint

        elseif arg isa Constraint.VoleConstraint
            if arg.is_empty
                is_known_empty = true
                return (refiners=refiners, is_group=is_group, is_known_empty=true)
            end
            is_group = is_group && arg.is_group
            refs = VoleRefiner.from_constraint(arg)
            append!(refiners, refs)

        elseif arg isa GAP.GapObj && Bool(GAP.Globals.IsPermGroup(arg))
            # Group G → Constraint.InGroup(G)
            refs = VoleRefiner.from_constraint(Constraint.in_group(arg))
            append!(refiners, refs)

        elseif arg isa GAP.GapObj && Bool(GAP.Globals.IsRightCoset(arg))
            # Coset → Constraint.InCoset(C)
            refs = VoleRefiner.from_constraint(Constraint.in_coset(arg))
            append!(refiners, refs)
            is_group = false

        elseif arg isa Integer
            # Integer k → LargestMovedPoint(k)
            refs = VoleRefiner.from_constraint(Constraint.largest_moved_point(Int(arg)))
            append!(refiners, refs)

        elseif isnothing(arg)
            is_known_empty = true
            return (refiners=refiners, is_group=is_group, is_known_empty=true)

        else
            error("Unrecognised constraint argument: $(typeof(arg)): $arg")
        end
    end

    return (refiners=refiners, is_group=is_group, is_known_empty=is_known_empty)
end
