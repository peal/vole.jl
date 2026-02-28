# Sprint: Vole.jl Implementation

## Current Status: Phase 0+1 Complete (Scaffold)

## Phases

### ✅ Phase 0: Repository Bootstrap
- [x] `Project.toml` with dependencies
- [x] `src/Vole.jl` — main module with core types
- [x] `src/Constraint.jl` — constraint constructors
- [x] `src/VoleRefiner.jl` — refiner constructors + conversion
- [x] `src/internal/util.jl` — bounds computation, constraint processing
- [x] `src/internal/comms.jl` — Rust subprocess + JSON protocol
- [x] `src/VoleFind.jl` — native interface
- [x] `src/Wrapper.jl` — high-level wrappers
- [x] `deps/build.jl` — Rust compilation
- [x] `test/runtests.jl` + test files
- [x] `.github/workflows/CI.yml`
- [x] `docs/`
- [x] `CLAUDE.md`, `SPRINT.md`, `README.md`

### 🔲 Phase 1: First Green Tests
- [ ] Symlink `rust/` to peal/vole rust directory
- [ ] Run `julia --project -e 'using Pkg; Pkg.build()'`
- [ ] Fix any type errors or missing imports
- [ ] Run `julia --project -e 'using Pkg; Pkg.test()'`
- [ ] Get basic tests green

### 🔲 Phase 2: Full Test Suite
- [ ] Port remaining test files
- [ ] Handle edge cases from GAP .tst files
- [ ] Property-based tests

### 🔲 Phase 3: GAP.jl Callback Integration
- [ ] Replace stub `_handle_refiner_callback` with real GAP.jl calls
- [ ] Test with non-symmetric group constraints (InGroup, Normalize, Centralize)
- [ ] Load BacktrackKit/GraphBacktracking via GAP.jl

### 🔲 Phase 4: OSCAR Integration
- [ ] Accept `Oscar.PermGroup` and `Oscar.PermGroupElem`
- [ ] Return Oscar types from all functions
- [ ] Package extension for Oscar

### 🔲 Phase 5: Docs & Release
- [ ] Complete Documenter.jl docs
- [ ] Register with Julia General Registry

### 🔲 Phase 6: Rust FFI (future)
- [ ] cdylib target in Cargo.toml
- [ ] ccall-based interface

## Known Issues / TODOs

1. **Rust directory**: Needs to be symlinked or copied. Currently assumed at `../rust/`
   relative to `Vole.jl/`. This means running `Pkg.build()` from within `Vole.jl/`
   will look for rust source at `Vole.jl/../rust/` = `git/vole/rust/` — which is correct
   if `Vole.jl/` is a sibling of the GAP `vole/` repo.

   **Alternative**: Add `rust/` as a git submodule pointing to peal/vole.

2. **GAP callback stubs**: `_handle_refiner_callback` in comms.jl currently returns
   conservative stubs. This means constraints requiring GAP callbacks (InGroup for
   non-symmetric groups, Normalize, Centralize, IsEven, IsOdd) may produce incorrect
   results until Phase 3 is complete.

3. **`_GapGroupRefiner` gap_id assignment**: The gap_id in the JSON for GapRefiner
   entries needs to be assigned sequentially at solve time. Currently done in
   `_solve` but needs verification.

4. **Bounds for GapRefiner constraints**: The `_get_bounds` function checks `_AnyRefiner`
   which includes `_GapGroupRefiner`. This should work correctly.
