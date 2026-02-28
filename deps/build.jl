# Build script for Vole.jl: compiles the Rust backend
# This runs automatically when you call `Pkg.build("Vole")`

using Pkg.Artifacts

rust_dir = joinpath(dirname(@__DIR__), "rust")

if !isdir(rust_dir)
    @error "Rust source directory not found at $rust_dir"
    exit(1)
end

if isnothing(Sys.which("cargo"))
    @warn "cargo not found; skipping Rust build. Install Rust from https://rustup.rs/"
else
    @info "Building Vole Rust backend (this may take a while on first build)..."
    cd(rust_dir) do
        run(`cargo build --release --quiet`)
    end
    @info "Vole Rust backend built successfully."
end
