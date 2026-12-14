# A Gaussian linear regression, the form of many models of chapters 5 and 6.

"""
    Regression(y, x::NamedTuple, a_sd, b_sd)
    Regression(y, x::NamedTuple, a_prior::Normal, b_prior::Normal)

A Gaussian linear regression of outcome `y` on the predictors in `x`, keyed by
the name of their slope. The priors of the intercept and of each slope are
`Normal(0, a_sd)` and `Normal(0, b_sd)`, or the given Normal distributions,
e.g. `Normal(10, 100)`. It stands for the Stan model

```stan
model {
  vector[N] mu = a + b1 * x1 + b2 * x2 + ...;
  a ~ normal(0, a_sd);        // or a_prior
  b1 ~ normal(0, b_sd);       // or b_prior
  ...
  sigma ~ exponential(1);
  y ~ normal(mu, sigma);
}
```

`turing_model(m)` is the Turing.jl model, with parameters `a`, the slopes as a
vector `b` and `sigma`. `turing_sample(m)` and `turing_quap(m)` fit it and name
the slopes after the keys of `x`, so `posterior_df` has the columns `a`, the
slope names in the order of `x`, and `sigma`. An empty `y` samples the priors.

### Example
```julia
m5_3 = Regression(d.D, (bA = d.A, bM = d.M), 0.2, 0.5)   # a, bA, bM, sigma
post5_3 = posterior_df(turing_sample(m5_3))
```
"""
struct Regression{X <: NamedTuple}
    y::Vector{Float64}       # outcome (empty: sample the priors)
    x::X                     # predictors, keyed by the name of their slope
    a_prior::Normal{Float64}
    b_prior::Normal{Float64}
end

Regression(y, x::NamedTuple, a_sd::Real, b_sd::Real) =
    Regression(y, x, Normal(0, a_sd), Normal(0, b_sd))

@model function regression_model(y, X, a_prior, b_prior)
    a ~ a_prior
    b ~ filldist(b_prior, size(X, 2))
    sigma ~ Exponential(1)
    mu = a .+ X * b
    for i in eachindex(y)
        y[i] ~ Normal(mu[i], sigma)
    end
end

"""
    turing_model(m::Regression)

The Turing.jl model of the regression `m`: parameters `a`, `b` (the slopes,
in the order of `m.x`) and `sigma`.
"""
turing_model(m::Regression) = regression_model(m.y,
    reduce(hcat, [collect(Float64, v) for v in values(m.x)]; init = zeros(length(first(values(m.x))), 0)),
    m.a_prior, m.b_prior)

slope_names(m::Regression) =
    Dict(Symbol("b[$i]") => Symbol(k) for (i, k) in enumerate(keys(m.x)))

turing_sample(m::Regression; kwargs...) =
    replacenames(turing_sample(turing_model(m); kwargs...), slope_names(m))

function turing_quap(m::Regression; init = nothing, kwargs...)
    if !isnothing(init)
        init = (a = init.a, b = [init[k] for k in keys(m.x)], sigma = init.sigma)
    end
    q = turing_quap(turing_model(m); init, kwargs...)
    names = [get(slope_names(m), Symbol(replace(n, r"^b\.(\d+)$" => s"b[\1]")), Symbol(n)) for n in q.names]
    TuringQuap(q.template, string.(names), q.mode, q.vcov, q.converged, q.map)
end

pointwise_loglik(m::Regression, r; kwargs...) = pointwise_loglik(turing_model(m), unname(m, r); kwargs...)

unname(m::Regression, chn::Chains) =
    replacenames(chn, Dict(v => k for (k, v) in slope_names(m)))
unname(::Regression, q::TuringQuap) = q
