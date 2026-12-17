using StatisticalRethinkingTuringPlutoSupport, Documenter

# CmdStan.jl activates the CmdStan extension (compare_with_stan's method).
using CmdStan

makedocs(
    sitename = "StatisticalRethinkingTuringPlutoSupport.jl",
    authors = "Rob Goedman and contributors.",
    modules = [StatisticalRethinkingTuringPlutoSupport, Base.get_extension(StatisticalRethinkingTuringPlutoSupport, :CmdStanExt)],
    checkdocs = :exports,
    repo = Remotes.GitHub("StatisticalRethinkingJulia", "StatisticalRethinkingTuringPlutoSupport.jl"),
    format = Documenter.HTML(prettyurls = haskey(ENV, "GITHUB_ACTIONS"), edit_link = "main"),
    pages = ["Home" => "index.md", "Contents" => "contents.md", "Example" => "example.md",
        "Functions" => "functions.md"],
)

deploydocs(
    repo = "github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl.git",
    devbranch = "main",
    push_preview = true,
)
