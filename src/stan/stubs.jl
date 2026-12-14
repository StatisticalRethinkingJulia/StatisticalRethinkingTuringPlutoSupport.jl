# Functions whose CmdStan.jl methods live in the CmdStanExt extension (`using CmdStan`),
# and `summary_value`, which works on any summary table.

"""
    compare_with_stan(name, prog, data, post; method = Sample(),
                      params = Symbol.(names(post)), kwargs...)
        -> (comparison, timing, fit, model)

Compile the Stan program `prog` and run it with CmdStan.jl (`kwargs` go to
`stan`, e.g. `seed` or `init`), then compare its posterior with the Turing.jl
draws `post` (see [`compare_posteriors`](@ref)).

* `comparison`: the `compare_posteriors` table, with a first column `model = name`.
* `timing`: a NamedTuple of elapsed seconds, a row of a timing table:
  * `turing_s`: the Turing.jl run, chains one after another (`turing_elapsed(post)`;
    `missing` when `post` has no time, e.g. draws from a quadratic approximation).
  * `stan_s`: the CmdStan run, chains in parallel.
  * `stan_chains_s`: Stan's own time of the chains (warmup and sampling), summed:
    the time the chains would take one after another, as `turing_s`.
  * `stan_compile_s`: compiling the Stan program; close to 0 when CmdStan.jl
    reuses an executable it built earlier.
* `fit`: the CmdStan.jl result; `model`: the compiled `StanModel`.

Defined by the CmdStanExt extension: needs `using CmdStan` (and a CmdStan
installation, see the CmdStan.jl README).
"""
function compare_with_stan end

"""
    fit_summary(fit::StanResult, pars = nothing; kwargs...) -> DataFrame

CmdStan's `stansummary` of `fit` as a `DataFrame`, restricted to `pars`
(Symbols or Strings) when given. A name selects the scalar of that name and
every element of a container (`:b` selects `"b[1]"`, `"b[2]"`, …). Names
that are not in the summary are ignored. Keywords go to `stan_summary`
(e.g. `percentiles = [5.5, 50, 94.5]`).

Replaces v10's `describe(m, [:a, :b])`. Defined by the CmdStanExt extension:
needs `using CmdStan`.
"""
function fit_summary end

"""
    summary_value(ms::DataFrame, par, stat)

The `stat` column of the row for parameter `par` in a summary table:
`model_summary(...)` (rows named in its `parameters` column) or
`fit_summary(...)` (rows named in its `name` column). Replaces v10's
`ms[:a, :mean]` indexing of summary DataFrames.

### Example
```julia
ms = model_summary(post, [:a, :b, :sigma])
summary_value(ms, :a, :mean) .+ summary_value(ms, :b, :mean) .* x
```
"""
function summary_value(ms::DataFrame, par, stat)
    col = "parameters" in names(ms) ? ms.parameters : ms.name
    i = findfirst(==(string(par)), string.(col))
    isnothing(i) && throw(ArgumentError("no row for parameter $(par)"))
    ms[i, Symbol(stat)]
end
