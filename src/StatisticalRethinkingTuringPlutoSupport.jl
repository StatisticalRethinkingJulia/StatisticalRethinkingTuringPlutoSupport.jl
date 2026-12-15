"""
    StatisticalRethinkingTuringPlutoSupport

The package the StatisticalRethinkingTuringPluto notebooks load (Statistical
Rethinking, 2nd edition, with the models of the StatisticalRethinkingCmdStanPluto
notebooks translated to Turing.jl).

It re-exports StatisticalRethinking.jl (the datasets and the functions the three
notebook projects share), Turing.jl and MCMCChains.jl, and adds the Turing code:
`turing_sample`, `posterior_df` and `pointwise_loglik` of its results,
`turing_summary`, `sampler_summary`, `turing_quap` (the quadratic approximation,
as rethinking's `quap()`), `Regression` and Bijectors' `ordered`.

Running the Stan version of a model next to its translation (`compare_with_stan`)
needs `using CmdStan`.
"""
module StatisticalRethinkingTuringPlutoSupport

using Reexport

@reexport using StatisticalRethinking
@reexport using Turing
@reexport using MCMCChains: MCMCChains, Chains, replacenames
using Turing: DynamicPPL
using Bijectors: ordered

import StatisticalRethinking: posterior_df, distr, pointwise_loglik
using MCMCDiagnosticTools: ess_rhat
import ForwardDiff
import ReverseDiff

# compare_with_stan, implemented in the CmdStanExt extension
include("stan/stubs.jl")

# Translated models: sampling with Turing.jl and its results
include("turing/sampling.jl")
include("turing/quap.jl")
include("turing/regression.jl")

# A MethodError for compare_with_stan says to load CmdStan.jl.
function __init__()
    Base.Experimental.register_error_hint(MethodError) do io, exc, argtypes, kwargs
        exc.f === compare_with_stan || return
        Base.get_extension(@__MODULE__, :CmdStanExt) === nothing || return
        print(io, "\n$(nameof(exc.f)) needs CmdStan.jl: run `using CmdStan` first.")
    end
end

export
    turing_sample,
    turing_summary,
    sampler_summary,
    turing_elapsed,
    draws_array,
    TuringQuap,
    turing_quap,
    Regression,
    turing_model,
    compare_with_stan,
    ordered

end # module
