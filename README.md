# StatisticalRethinkingTuringPlutoSupport.jl

[![CI](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/actions/workflows/CI.yml)
[![Coverage](https://codecov.io/gh/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl)

The package the
[StatisticalRethinkingTuringPluto.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPluto.jl) notebooks
load. They work through *Statistical Rethinking* (2nd edition) with Pluto, using
[Turing.jl](https://github.com/TuringLang/Turing.jl) for the models. The models are
translations of the Stan models in
[StatisticalRethinkingCmdStanPluto.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingCmdStanPluto.jl);
Stan (through [CmdStan.jl](https://github.com/StanJulia/CmdStan.jl) v7) remains available to
check a translation against the original: load CmdStan.jl next to this package
(`using CmdStan`) and the CmdStanExt package extension adds `compare_with_stan`.

This package re-exports
[StatisticalRethinking.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinking.jl) v6,
which holds the datasets and the functions the three notebook projects share (summaries,
intervals, model comparison, the Stan-style lpmfs, plotting and causal-graph extensions).
This package only adds the Turing.jl code.

## Installation

The package is registered in Julia's General registry:

```julia
using Pkg
Pkg.add("StatisticalRethinkingTuringPlutoSupport")
```

The StatisticalRethinkingTuringPluto notebooks use a clone in `~/.julia/dev`
next to that project, which finds it there through `[sources]`:

```
$ cd ~/.julia/dev
$ git clone https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl.git StatisticalRethinkingTuringPlutoSupport
```

This package needs Julia 1.11 or later. Running the Stan version of a model also needs
CmdStan.jl in the environment (`using CmdStan`) and a CmdStan installation (≥ 2.40); see the
CmdStan.jl README. The Turing.jl models need neither.

## Contents

Everything StatisticalRethinking.jl exports (see its README), and on top of Turing.jl:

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

## Usage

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

A DAG, as in chapter 6:

```julia
using CausalInference

dag_6_1 = DAG("dag{ U [unobserved]; X -> Y; X <- U <- A -> C -> Y; U -> B <- C }")
adjustment_sets(dag_6_1, :X, :Y)      # [[:A], [:C]]
```

## Issues, comments and questions

Please file issues, comments and questions
[here](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/issues).
Pull requests are also welcome.
