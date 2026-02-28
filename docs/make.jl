using Documenter, Vole

makedocs(
    sitename = "Vole.jl",
    format = Documenter.HTML(prettyurls = get(ENV, "CI", nothing) == "true"),
    modules = [Vole],
    pages = [
        "Home" => "index.md",
        "Interface" => "interface.md",
        "Wrappers" => "wrapper.md",
        "Constraints" => "constraints.md",
        "Refiners" => "refiners.md",
    ],
)

deploydocs(
    repo = "github.com/peal/Vole.jl.git",
    push_preview = true,
)
