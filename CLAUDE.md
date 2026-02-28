# CLAUDE.md

## Project Overview

**Vole.jl** is a Julia package implementing backtrack search algorithms in finite
permutation groups. It wraps the Vole Rust engine (from the GAP Vole package)
with a Julia API backed by GAP.jl for group-theoretic types.

- GitHub: https://github.com/peal/Vole.jl (planned)
- Based on: https://github.com/peal/vole (GAP package)

## Repository Structure

```
Vole.jl/
├── Project.toml          # Julia package manifest
├── src/
│   ├── Vole.jl           # Main module, exports, includes
│   ├── Constraint.jl     # module Constraint (constraint constructors)
│   ├── VoleRefiner.jl    # module VoleRefiner (refiner constructors + conversion)
│   ├── VoleFind.jl       # module VoleFind (native interface)
│   ├── Wrapper.jl        # High-level wrapper functions
│   └── internal/
│       ├── util.jl       # Bounds computation, constraint processing
│       └── comms.jl      # Rust subprocess + JSON protocol
├── rust/                 # Rust source (symlink or copy from peal/vole)
├── deps/
│   └── build.jl          # Runs cargo build --release
├── test/
│   ├── runtests.jl       # Test entry point
│   └── test_*.jl         # Individual test files
├── docs/
│   ├── make.jl
│   └── src/
└── .github/workflows/CI.yml
```

## Commands

```bash
# Build Rust binary
julia --project -e 'using Pkg; Pkg.build()'

# Run tests
julia --project -e 'using Pkg; Pkg.test()'

# Interactive
julia --project
```

## Architecture

```
Julia API (Vole module)
    ↓ JSON/pipe
Rust engine (rust/target/release/vole)
    ↓ JSON callbacks
GAP.jl (in-process, via GAP package)
```

The JSON protocol (from gap/internal/comms.gi):
- Julia sends: `{"config": {...}, "constraints": [...]}`
- Rust responds with one of:
  - `["end", result]` — search complete
  - `["error", msg]` — fatal error
  - `["canonicalmin", partition]` — request canonical min (Julia responds)
  - `["refiner", id, type, args]` — GAP refiner callback

## Key Design Decisions

- `Constraint.*` functions return `Constraint.VoleConstraint` objects
- `VoleRefiner.*` functions return `_VoleRefiner` objects (JSON-ready)
- Conversion `VoleConstraint → [_VoleRefiner]` via `VoleRefiner.from_constraint`
- `_GapGroupRefiner` handles constraints requiring GAP callbacks (non-symmetric groups)
- Include order in `Vole.jl` matters: types before submodules, submodules before
  internal utils that use them

## Coding Conventions

- 4-space indentation in Julia files
- Use `GAP.GapObj` for all GAP object type annotations
- Always call `Bool(GAP.Globals.IsXxx(...))` to convert GAP booleans to Julia bools
- Use `Int(x)` when converting GAP integers to Julia integers
- Return `nothing` where GAP returns `fail`
- Action symbols: `:on_sets`, `:on_tuples`, `:on_digraphs`, etc.

## Commit Rules

**IMPORTANT:** Before completing any task, run `/commit` to commit changes.

- Only commit files modified in this session
- Use atomic commits with descriptive messages
- Do not push unless explicitly asked
