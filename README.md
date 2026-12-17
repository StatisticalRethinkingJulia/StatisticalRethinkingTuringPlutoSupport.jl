# StatisticalRethinkingTuringPlutoSupport.jl

[![CI](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/actions/workflows/CI.yml)
[![Coverage](https://codecov.io/gh/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl)

The support package of the [StatisticalRethinkingTuringPluto.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPluto.jl) notebooks, which work through *Statistical Rethinking* (2nd edition) with [Turing.jl](https://github.com/TuringLang/Turing.jl) and [Pluto](https://plutojl.org). It re-exports [StatisticalRethinking.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinking.jl) v6, the shared base of the three notebook projects (datasets via `sr_datadir`, summaries, intervals, model comparison, plotting and causal-graph extensions), and adds only the Turing.jl code.

## Usage

To work through the book, you don't install this package yourself: use the [StatisticalRethinkingTuringPluto.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPluto.jl) notebooks. Their project depends on this package, so installing the notebook project (`Pkg.instantiate()`) installs it, together with StatisticalRethinking.jl, and each notebook loads it with one `using` line. [Running the notebooks](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/#Running-the-notebooks) shows the steps.

The [StatisticalRethinking.jl documentation](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/) describes the three notebook projects and how the packages fit together.

## Installation (for updates or maintenance)

Add the package yourself only to work on it, or to use its functions outside the notebooks:

```julia
julia> using Pkg
julia> Pkg.add("StatisticalRethinkingTuringPlutoSupport")
```

Julia 1.11 or later. The Turing.jl models need nothing else. Only `compare_with_stan`, which runs the Stan version of a model to check a translation, needs CmdStan.jl (`using CmdStan`, a weak dependency that activates this package's CmdStan extension) and a CmdStan installation (≥ 2.40).

## Contents

Everything StatisticalRethinking.jl exports (see its [Functions](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/functions/) page), and on top of Turing.jl:

| Function | Does | Stan counterpart |
|---|---|---|
| `turing_sample(model; sampler, ndraws, nchains, rng, ensemble, init)` | NUTS on a Turing `@model`, several chains, as `MCMCChains.Chains` | `stan(m, Sample(); data, init)` |
| `turing_quap(model; init)` | quadratic approximation: posterior mode and covariance; `distr(q)`, `posterior_df(q; draws)` | `quap(m; data, init)` |
| `Regression(y, (b1 = x1, …), a_sd, b_sd)`, `turing_model(m)` | a Gaussian linear regression and its Turing model; `turing_sample(m)` and `turing_quap(m)` name the slopes `b1`, …; the priors can also be given as `Normal` distributions | the regressions of chapters 5 and 6 |
| `posterior_df(chn)` | draws as a DataFrame with Stan-style column names (`mu`, `b.1`, `S.1.2`) | `posterior_df(fit)` |
| `draws_array(chn)` | draws × chains × parameter elements | |
| `turing_summary(chn)` | mean, sd, bulk ESS and R̂ per parameter element | `fit_summary(fit)` |
| `turing_summary(post)` | the same for a table of draws, including columns computed from them | |
| `sampler_summary(chn)` | acceptance rate, tree depth, divergences and step size per chain | CmdStan's diagnostics |
| `pointwise_loglik(model, chn)`, `pointwise_loglik(model, q; draws, rng)` | draws × observations log likelihood, of a NUTS result or of draws from a quadratic approximation `q`, for `compare_models`, `psisloo`, `waic` | `log_lik` in `generated quantities` |
| `ordered(d)` (from Bijectors.jl) | a distribution over increasing vectors | Stan's `ordered[n]` |
| `compare_with_stan(name, prog, data, post; method, params, kwargs...)` | (needs `using CmdStan`) compiles and runs the Stan program, compares with `post` (`compare_posteriors`); also returns the elapsed times (`turing_s`, `stan_s`, `stan_chains_s`, `stan_compile_s`) | |
| `turing_elapsed(chn)`, `turing_elapsed(post)` | elapsed time of a Turing run (kept as metadata of `posterior_df(chn)`) | |

Without CmdStan.jl, calling `compare_with_stan` gives a `MethodError` that says to load it.
With CmdStan.jl loaded, StatisticalRethinking.jl's CmdStan extension adds `posterior_df`,
`fit_summary`, `distr` and `loglik` for CmdStan.jl results.

Re-exported: StatisticalRethinking.jl, Turing.jl, and `Chains` and `replacenames` from MCMCChains.jl.

## Example

A model is a Turing.jl `@model` function of the data. Constraints come from the
support of the priors: `sigma ~ Uniform(0, 50)` keeps `sigma` in (0, 50).

```julia
using CairoMakie
using StatisticalRethinkingTuringPlutoSupport     # StatisticalRethinking.jl and Turing.jl

howell = CSV.read(sr_datadir("Howell1.csv"), DataFrame)
adults = howell[howell.age .>= 18, :]

@model function m4_1(height)
    mu ~ Normal(178, 20)
    sigma ~ Uniform(0, 50)
    for i in eachindex(height)
        height[i] ~ Normal(mu, sigma)
    end
end

chn = turing_sample(m4_1(adults.height))
turing_summary(chn)

post = posterior_df(chn)
hpdi(post.mu)
trankplot(post, "mu")
```

The same model with Stan, to check the translation:

```julia
using CmdStan     # loads the CmdStan extensions

m4_1s = StanModel("m4_1", "
data { int N; vector[N] height; }
parameters { real mu; real<lower=0, upper=50> sigma; }
model {
    mu ~ normal(178, 20);
    height ~ normal(mu, sigma);
}")

fit = stan(m4_1s, Sample(); data = (N = nrow(adults), height = adults.height))
compare_posteriors(post, posterior_df(fit); labels = ("turing", "stan"))
```

## License

The code in this package is released under the [MIT License](LICENSE.md). The datasets come with StatisticalRethinking.jl and remain under the terms of their original sources.

## Questions and issues

Please open an [issue](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/issues) for problems or questions. Pull requests are welcome.
