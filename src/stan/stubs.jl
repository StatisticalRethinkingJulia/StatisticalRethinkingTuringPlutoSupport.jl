# compare_with_stan is implemented in the CmdStanExt extension (`using CmdStan`).

"""
    compare_with_stan(name, prog, data, post; method = Sample(),
                      params = Symbol.(names(post)), kwargs...)
        -> (comparison, timing, fit, model)

Compile the Stan program `prog` and run it with CmdStan.jl (`kwargs` go to
`stan`, e.g. `seed` or `init`), then compare its posterior with the Turing.jl
draws `post` (see [`compare_posteriors`](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/stable/functions/#StatisticalRethinking.compare_posteriors)).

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
