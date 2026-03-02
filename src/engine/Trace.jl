# Trace.jl — Symmetry and canonical tracing for backtrack search.
# Port of rust/src/vole/trace.rs

# ─── hash ─────────────────────────────────────────────────────────────────────

"""Map any value to a UInt64 for use as a trace reason."""
@inline _qhash(x) = UInt64(hash(x))
@inline _qhash(x::UInt64) = x
@inline _qhash(x::Int) = reinterpret(UInt64, Int64(x))

# ─── trace events ─────────────────────────────────────────────────────────────

# kind constants matching Rust enum declaration order (for ordering)
const _TE_SPLIT      = 0
const _TE_FULLGRAPH  = 1
const _TE_END        = 2
const _TE_ENDREFINE  = 3
const _TE_ENDTRACE   = 4
const _TE_FACT       = 5
const _TE_NOSPLIT    = 6

struct TraceEvent
    kind::Int
    cell::Int
    size::Int
    reason::UInt64
end

@inline TE_split(cell, size, reason)    = TraceEvent(_TE_SPLIT,     cell, size, reason)
@inline TE_nosplit(cell, reason)        = TraceEvent(_TE_NOSPLIT,   cell, 0,    reason)
@inline TE_end()                        = TraceEvent(_TE_END,       0,    0,    0)
@inline TE_endrefine()                  = TraceEvent(_TE_ENDREFINE, 0,    0,    0)
@inline TE_endtrace()                   = TraceEvent(_TE_ENDTRACE,  0,    0,    0)
@inline TE_fact(reason)                 = TraceEvent(_TE_FACT,      0,    0,    reason)
@inline TE_fullgraph(hash::UInt64)      = TraceEvent(_TE_FULLGRAPH, 0,    0,    hash)

function Base.isless(a::TraceEvent, b::TraceEvent)
    a.kind   != b.kind   && return a.kind   < b.kind
    a.cell   != b.cell   && return a.cell   < b.cell
    a.size   != b.size   && return a.size   < b.size
    return a.reason < b.reason
end

# ─── tracing type bitmask ─────────────────────────────────────────────────────

const _TT_SYMMETRY  = 0x01
const _TT_CANONICAL = 0x02
const _TT_BOTH      = 0x03
const _TT_NONE      = 0x00

# ─── Tracer struct ────────────────────────────────────────────────────────────

mutable struct Tracer
    pos::Int
    pos_stack::Vector{Int}

    tracing::UInt8          # bitmask: _TT_SYMMETRY | _TT_CANONICAL
    tracing_stack::Vector{UInt8}

    symmetry_trace::Vector{TraceEvent}
    canonical_trace::Vector{TraceEvent}
    canonical_version::Int
end

Tracer() = Tracer(1, Int[], _TT_BOTH, UInt8[], TraceEvent[], TraceEvent[], 0)

@inline tracing_symmetry(t::Tracer)  = (t.tracing & _TT_SYMMETRY)  != 0
@inline tracing_canonical(t::Tracer) = (t.tracing & _TT_CANONICAL) != 0
@inline canonical_version(t::Tracer) = t.canonical_version

# ─── tracer_add! ─────────────────────────────────────────────────────────────

"""
    tracer_add!(tracer, event) → Bool

Add an event to the trace; returns `false` if search should backtrack.
"""
function tracer_add!(t::Tracer, event::TraceEvent)
    pos = t.pos

    if tracing_symmetry(t)
        slen = length(t.symmetry_trace)
        if pos <= slen
            if t.symmetry_trace[pos] != event
                # Deviate: disable symmetry tracing
                t.tracing &= ~_TT_SYMMETRY
            end
        else
            @assert pos == slen + 1
            push!(t.symmetry_trace, event)
        end
    end

    if tracing_canonical(t)
        clen = length(t.canonical_trace)
        if pos <= clen
            cmp = event < t.canonical_trace[pos] ? -1 :
                  event > t.canonical_trace[pos] ?  1 : 0
            if cmp == -1
                # Found a better (smaller) canonical trace
                resize!(t.canonical_trace, pos - 1)
                push!(t.canonical_trace, event)
                t.canonical_version += 1
            elseif cmp == 1
                # Worse than canonical — disable canonical tracing
                t.tracing &= ~_TT_CANONICAL
            end
            # cmp == 0: equal, continue
        else
            @assert pos == clen + 1
            push!(t.canonical_trace, event)
        end
    end

    t.pos += 1

    return t.tracing != _TT_NONE
end

# ─── backtracking ─────────────────────────────────────────────────────────────

function tracer_save_state!(t::Tracer)
    push!(t.pos_stack,     t.pos)
    push!(t.tracing_stack, t.tracing)
end

function tracer_restore_state!(t::Tracer)
    t.pos     = pop!(t.pos_stack)
    t.tracing = pop!(t.tracing_stack)
end

state_depth(t::Tracer) = length(t.pos_stack)
