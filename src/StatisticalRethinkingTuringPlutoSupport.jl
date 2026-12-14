"""
    StatisticalRethinkingTuringPlutoSupport

Support functions and datasets for the StatisticalRethinkingTuringPluto notebooks
(Statistical Rethinking, 2nd edition, with the models of the
StatisticalRethinkingCmdStanPluto notebooks translated to Turing.jl).

The functions were taken from StatisticalRethinking.jl and
RegressionAndOtherStories.jl, so the notebooks only need this one package.
It re-exports Turing.jl and MCMCChains.jl, and adds `turing_sample`,
`posterior_df`, `turing_summary`, `sampler_summary`, `pointwise_loglik`,
`turing_quap` (the quadratic approximation, as rethinking's `quap()`) and
Stan-style log probability functions (`binomial_logit_lpmf`, …) on top of them.

CmdStan.jl is optional: with `using CmdStan` a notebook can run the Stan
version of a model next to its translation (`compare_with_stan`, and
`posterior_df`, `fit_summary`, `distr` of Stan fits). It has the shared notebook
code (`notebook_layout`). The CmdStan, plotting and causal-graph functions live in
package extensions and become available once CmdStan, Makie/CairoMakie,
CausalInference or GraphViz is loaded.
"""
module StatisticalRethinkingTuringPlutoSupport

using Reexport

@reexport using CSV, DataFrames, Distributions
@reexport using StatsBase, Statistics, Random, LinearAlgebra
@reexport using NamedArrays, KernelDensity, LaTeXStrings, Graphs
@reexport using Turing
@reexport using MCMCChains: MCMCChains, Chains, replacenames
using Turing: DynamicPPL
using Bijectors: ordered

using PSIS: PSIS
using StatsFuns: logistic, logsumexp, log1pexp, softmax, logaddexp, log1mexp
using SpecialFunctions: loggamma, logabsbinomial
using MCMCDiagnosticTools: ess_rhat
import ForwardDiff
import ReverseDiff
using CategoricalArrays: CategoricalArrays
using DocStringExtensions: SIGNATURES

"""
Default figure size used by the plotting functions and the notebooks.
"""
default_figure_resolution = (1100, 600)

"""
    sr_datadir(parts...)

Path to a dataset shipped with StatisticalRethinkingTuringPlutoSupport.

### Example
```julia
df = CSV.read(sr_datadir("Howell1.csv"), DataFrame)
```
"""
sr_datadir(parts...) = normpath(joinpath(@__DIR__, "..", "data", parts...))

# General helpers (from RegressionAndOtherStories.jl)
include("general/hpdi.jl")
include("general/PI.jl")
include("general/link.jl")
include("general/lin.jl")
include("general/estimparam.jl")
include("general/meanlowerupper.jl")
include("general/simulate.jl")
include("general/logprob.jl")
include("general/model_summary.jl")
include("general/scale.jl")

# Chapter 6 and 7 helpers (from StatisticalRethinking.jl)
include("rethinking/sim_happiness.jl")
include("rethinking/create_observation_matrix.jl")
include("rethinking/sim_train_test.jl")
include("rethinking/lppd.jl")
include("rethinking/psis.jl")
include("rethinking/sample_dataframe.jl")

# Model comparison, and the functions the CmdStanExt extension adds methods to
include("general/compare_models.jl")
include("stan/stubs.jl")
include("notebook/layout.jl")

# Translated models: sampling with Turing.jl and its results
include("turing/sampling.jl")
include("turing/compare.jl")
include("turing/lpmf.jl")
include("turing/quap.jl")
include("turing/regression.jl")

# Internal utilities for the plotting extensions
include("utilities/bin_vector.jl")
include("utilities/rank_vector.jl")

# Function stubs and types filled in by the package extensions
include("plotting/stubs.jl")
include("causal/dag_types.jl")
include("causal/dag.jl")
include("causal/stubs.jl")

# A MethodError for a CmdStan function says to load CmdStan.jl.
function __init__()
    Base.Experimental.register_error_hint(MethodError) do io, exc, argtypes, kwargs
        exc.f in (compare_with_stan, fit_summary) || return
        Base.get_extension(@__MODULE__, :CmdStanExt) === nothing || return
        print(io, "\n$(nameof(exc.f)) needs CmdStan.jl: run `using CmdStan` first.")
    end
end

export
    default_figure_resolution,
    sr_datadir,
    logistic,
    logsumexp,
    log1pexp,
    softmax,
    logaddexp,
    log1mexp,
    posterior_df,
    fit_summary,
    summary_value,
    distr,
    notebook_layout,
    turing_sample,
    turing_summary,
    sampler_summary,
    turing_elapsed,
    draws_array,
    TuringQuap,
    turing_quap,
    quap_summary,
    Regression,
    turing_model,
    compare_posteriors,
    compare_with_stan,
    pointwise_loglik,
    binomial_logit_lpmf,
    poisson_log_lpmf,
    categorical_logit_lpmf,
    neg_binomial_2_log_lpmf,
    ordered_logistic_lpmf,
    ordered

end # module
