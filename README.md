# StatisticalRethinkingTuringPlutoSupport.jl

[![CI](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPlutoSupport.jl/actions/workflows/CI.yml)

Support functions and datasets for the
[StatisticalRethinkingTuringPluto.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingTuringPluto.jl) notebooks,
which work through *Statistical Rethinking* (2nd edition) with Pluto, using
[Turing.jl](https://github.com/TuringLang/Turing.jl) for the models. The models are
translations of the Stan models in
[StatisticalRethinkingCmdStanPluto.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingCmdStanPluto.jl);
Stan (through [CmdStan.jl](https://github.com/StanJulia/CmdStan.jl) v7) remains available to
check a translation against the original: load CmdStan.jl next to this package
(`using CmdStan`) and the CmdStanExt package extension adds the Stan functions.

This package started as a copy of
[StatisticalRethinkingDHMCPlutoSupport.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinkingDHMCPlutoSupport.jl):
the datasets and the general, chapter, plotting and causal-inference helpers are the same;
the DynamicHMC.jl helpers are replaced by Turing.jl helpers.

Most functions come from
[StatisticalRethinking.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinking.jl) and
[RegressionAndOtherStories.jl](https://github.com/RegressionAndOtherStoriesJulia/RegressionAndOtherStories.jl).
Collecting only what the notebooks use in one package keeps their dependency tree small.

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

Always available after `using StatisticalRethinkingTuringPlutoSupport`:

* Data: `sr_datadir` and the datasets the notebooks read
  (`Boxes.csv`, `Howell1.csv`, `Hurricanes.csv`, `Kline.csv`, `Kline2.csv`,
  `Lynx_Hare.csv`, `Moralizing_gods.csv`, `Panda_nuts.csv`, `Primates301.csv`,
  `Primates301_tree.csv`, `Trolley.csv`, `UCBadmit.csv`, `WaffleDivorce.csv`, `bangladesh.csv`,
  `cars.csv`, `cherry_blossoms.csv`, `chimpanzees.csv`, `islandsDistMatrix.csv`, `kl_dyads.csv`,
  `kl_households.csv`, `milk.csv`, `nettle.csv`, `reedfrogs.csv`, `rugged.csv`, `tulips.csv`).
* Summaries and intervals: `model_summary`, `hpdi`, `PI`, `estimparam`, `meanlowerupper`.
* Posterior helpers: `link`, `lin`, `simulate`, `logprob`, `lppd`, `psisloo`, `pk_qualify`, `waic`, `var2`, `scale!` / `scale_df_cols!`.
* Chapter 6 and 7 helpers: `sim_happiness`, `create_observation_matrix`, `sim_train_test`.
* `logistic` (from StatsFuns) and `default_figure_resolution`.
* `DAG("X -> Y; X <- U -> Y; U [unobserved]")`: a DAG written as for R's `dagitty`, without data. See the CausalInference functions below.
* DAG types returned by the CausalInference extension: `AbstractDAG`, `PCDAG`, `FCIDAG`, `GESDAG`.
* Translated models, on top of Turing.jl:

  | Function | Does | Stan counterpart |
  |---|---|---|
  | `turing_sample(model; sampler, ndraws, nchains, rng, ensemble, init)` | NUTS on a Turing `@model`, several chains, as `MCMCChains.Chains` | `stan(m, Sample(); data, init)` |
  | `turing_quap(model; init)` | quadratic approximation: posterior mode and covariance; `distr(q)`, `posterior_df(q; draws)`, `quap_summary(q)` | `quap(m; data, init)` |
  | `Regression(y, (b1 = x1, …), a_sd, b_sd)`, `turing_model(m)` | a Gaussian linear regression and its Turing model; `turing_sample(m)` and `turing_quap(m)` name the slopes `b1`, …; the priors can also be given as `Normal` distributions | the regressions of chapters 5 and 6 |
  | `posterior_df(chn)` | draws as a DataFrame with Stan-style column names (`mu`, `b.1`, `S.1.2`) | `posterior_df(fit)` |
  | `draws_array(chn)` | draws × chains × parameter elements | |
  | `turing_summary(chn)` | mean, sd, bulk ESS and R̂ per parameter element | `fit_summary(fit)` |
  | `turing_summary(post)` | the same for a table of draws, including columns computed from them | |
  | `sampler_summary(chn)` | acceptance rate, tree depth, divergences and step size per chain | CmdStan's diagnostics |
  | `pointwise_loglik(model, chn)`, `pointwise_loglik(model, q; draws, rng)` | draws × observations log likelihood, of a NUTS result or of draws from a quadratic approximation `q`, for `compare_models`, `psisloo`, `waic` | `log_lik` in `generated quantities` |
  | `binomial_logit_lpmf`, `poisson_log_lpmf`, `categorical_logit_lpmf`, `neg_binomial_2_log_lpmf`, `ordered_logistic_lpmf` | numerically stable log probabilities on the scale of the linear predictor, for `@addlogprob!` | the Stan functions of the same name |
  | `ordered(d)` (from Bijectors.jl) | a distribution over increasing vectors | Stan's `ordered[n]` |
  | `compare_posteriors(post, post_stan)` | means and sds of two posteriors side by side | |
  | `compare_with_stan(name, prog, data, post; method, params, kwargs...)` | compiles and runs the Stan program, compares with `post`; also returns the elapsed times (`turing_s`, `stan_s`, `stan_chains_s`, `stan_compile_s`) | |
  | `turing_elapsed(chn)`, `turing_elapsed(post)` | elapsed time of a Turing run (kept as metadata of `posterior_df(chn)`) | |

  Also exported: `logsumexp`, `log1pexp` and `softmax` (from StatsFuns).

* Shared notebook code:

  | Function | Does | Replaces (Stan.jl v10) |
  |---|---|---|
  | `summary_value(ms, :a, :mean)` | one statistic for one parameter from a `fit_summary`/`model_summary` table | `ms[:a, :mean]` |
  | `compare_models("m1" => ll1, "m2" => ll2)` | WAIC/PSIS comparison of pointwise log likelihoods, as R's `compare()` | |
  | `notebook_layout(; left, right)` | the page-width `<style>` cell | the `html"<style>…"` cell |

* Re-exported: Turing.jl, `Chains` and `replacenames` from MCMCChains.jl, CSV, DataFrames, Distributions, StatsBase, Statistics, Random, LinearAlgebra,
  NamedArrays, KernelDensity, LaTeXStrings and Graphs.

Through package extensions, once the other packages are loaded:

| Load | Adds |
|---|---|
| CmdStan | `compare_with_stan(name, prog, data, post)`; for CmdStan.jl results `posterior_df(fit)` (draws as a DataFrame, no `chain`/`draw`/`__` columns; Stan.jl v10's `read_samples(m, :dataframe)`), `posterior_df(q)` and `distr(q)` of a `quap` result (v10's `sample(qm)`, `qm.distr`), `fit_summary(fit, [:a, :b])` (`stansummary` rows; v10's `describe(m, [:a, :b])`), and `loglik(fit)` for `compare_models` |
| Makie (or CairoMakie) | `trankplot`, `plot_chains`, `pairplot`, `plot_model_coef`, `getellipsepoints` |
| Makie and CmdStan | `plot_model_coef([fit1, fit2], [:a, :b])` for a vector of `StanResult`s |
| CausalInference | `adjustment_sets`, `implied_independencies`, `equivalent_dags` and `instrumental_variables`, as in R's `dagitty` |
| CausalInference | `create_pcalg_gauss_dag`, `create_pcalg_cmi_dag`, `create_fci_dag`, `create_ges_dag`, `all_paths`, `skeleton_graph`, `to_gv`, and `dsep` / `backdoor_criterion` / `is_collider` / `list_backdoor_adjustment` methods for the DAG types |
| GraphViz and CairoMakie | `gvplot`, `create_png_image` |

## Usage

A model is a Turing.jl `@model` function of the data. Constraints come from the
support of the priors: `sigma ~ Uniform(0, 50)` keeps `sigma` in (0, 50).

```julia
using CairoMakie
using StatisticalRethinkingTuringPlutoSupport     # also loads Turing.jl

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
using CmdStan     # loads the CmdStanExt extension

m4_1s = StanModel("m4_1", "
data { int N; vector[N] height; }
parameters { real mu; real<lower=0, upper=50> sigma; }
model {
    mu ~ normal(178, 20);
    height ~ normal(mu, sigma);
}")

fit = stan(m4_1s, Sample(); data = (N = nrow(adults), height = adults.height))
compare_posteriors(post, posterior_df(fit))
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
