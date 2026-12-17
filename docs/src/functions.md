```@meta
CurrentModule = StatisticalRethinkingTuringPlutoSupport
```

# Functions

The functions this package adds; everything StatisticalRethinking.jl exports is documented on its
[Functions](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/functions/) page.

```@docs
StatisticalRethinkingTuringPlutoSupport
```

## Sampling and quadratic approximation

```@docs
turing_sample
turing_quap
TuringQuap
```

## Models

```@docs
Regression
turing_model
```

## Results

```@docs
posterior_df(::Chains)
posterior_df(::TuringQuap)
distr(::TuringQuap)
draws_array
turing_summary
sampler_summary
turing_elapsed
pointwise_loglik(::DynamicPPL.Model, ::Chains)
pointwise_loglik(::DynamicPPL.Model, ::TuringQuap)
```

## Comparing with Stan

```@docs
compare_with_stan
```
