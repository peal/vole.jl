using Documenter, Vole

makedocs(
    sitename = "Vole.jl",
    format = Documenter.HTML(
        prettyurls = get(ENV, "CI", nothing) == "true",
        canonical = "https://peal.github.io/Vole.jl/stable",
    ),
    modules = [Vole, Vole.Constraint, Vole.VoleFind, Vole.VoleRefiner],
    pages = [
        "Home"        => "index.md",
        "Tutorial"    => "tutorial.md",
        "Wrappers"    => "wrapper.md",
        "Interface"   => "interface.md",
        "Constraints" => "constraints.md",
        "Refiners"    => "refiners.md",
    ],
    checkdocs = :exports,
    warnonly  = true,
)

deploydocs(
    repo = "github.com/peal/Vole.jl.git",
    push_preview = true,
)
