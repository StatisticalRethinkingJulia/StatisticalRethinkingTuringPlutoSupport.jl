# The quadratic approximation of a Turing.jl model, as rethinking's quap().

"""
The result of [`turing_quap`](@ref): the posterior mode and covariance of the
quadratic approximation, on the scale of the parameters.

* `names`: parameter element names, as in `posterior_df` (`"mu"`, `"b.1"`, …)
* `mode`: the posterior mode, one value per name
* `vcov`: the covariance of the approximation
* `converged`: whether the optimizer converged to a mode (the negative Hessian
  there is positive definite)
* `map`: Turing's `maximum_a_posteriori` result
"""
struct TuringQuap{P<:NamedTuple,M}
    template::P
    names::Vector{String}
    mode::Vector{Float64}
    vcov::Matrix{Float64}
    converged::Bool
    map::M
end

# Parameters as a flat vector (column-major within an array) and back.
flat_values(θ::NamedTuple) = reduce(vcat, [vec(collect(Float64, v isa Real ? [v] : v)) for v in values(θ)];
    init = Float64[])
flat_names(θ::NamedTuple) =
    reduce(vcat, [v isa Real ? [string(k)] :
        String[join((k, Tuple(i)...), ".") for i in vec(CartesianIndices(v))] for (k, v) in pairs(θ)];
        init = String[])

function unflatten(template::NamedTuple, v::AbstractVector)
    i = Ref(0)
    vals = map(values(template)) do x
        if x isa Real
            i[] += 1
            v[i[]]
        else
            n = length(x)
            y = reshape(v[i[] + 1:i[] + n], size(x))
            i[] += n
            y
        end
    end
    NamedTuple{keys(template)}(vals)
end

"""
    turing_quap(model; init = nothing, kwargs...) -> TuringQuap

The quadratic approximation of the posterior of the Turing.jl `model`, as
rethinking's `quap()` computes it: the posterior mode (Turing's
`maximum_a_posteriori`, on the scale of the parameters, without a Jacobian),
and a Normal distribution at the mode whose covariance is the inverse of the
negative Hessian of the log density there.

`init` is a NamedTuple of starting values for the optimizer. Other keywords go
to `maximum_a_posteriori`.

Use `distr(q)` for the approximation as a distribution, `posterior_df(q; draws)`
for draws from it (rethinking's `extract.samples`) and `quap_summary(q)` for
rethinking's `precis()`.

### Example
```julia
q = turing_quap(m4_1(adults.height); init = (mu = 170.0, sigma = 10.0))
q.mode, q.vcov
```
"""
function turing_quap(model::DynamicPPL.Model; init = nothing, kwargs...)
    kw = isnothing(init) ? (; kwargs...) : (; initial_params = InitFromParams(init), kwargs...)
    mp = maximum_a_posteriori(model; kw...)
    template = (; (Symbol(string(k)) => v for (k, v) in pairs(mp.params))...)
    x̂ = flat_values(template)
    f(x) = logjoint(model, unflatten(template, x))
    H = ForwardDiff.hessian(f, x̂)
    # At a mode the negative Hessian is positive definite. It is not when the
    # optimizer stopped elsewhere, e.g. at a bound of a constrained parameter:
    # then the approximation is not usable; try another `init`.
    at_mode = isposdef(Symmetric(-H))
    at_mode || @warn "turing_quap: the negative Hessian is not positive definite, so this is not a mode; try another `init`." mode = x̂
    V = at_mode ? inv(Symmetric(-H)) : pinv(-H)
    converged = string(mp.optim_result.retcode) == "Success" && at_mode
    TuringQuap(template, flat_names(template), x̂, Matrix((V + V') / 2), converged, mp)
end

"""
    distr(q::TuringQuap)

The quadratic approximation as a distribution: `Normal` for one parameter,
otherwise `MvNormal` over `q.names`.
"""
function distr(q::TuringQuap)
    length(q.mode) == 1 && return Normal(q.mode[1], sqrt(q.vcov[1, 1]))
    MvNormal(q.mode, q.vcov)
end

"""
    posterior_df(q::TuringQuap; draws = 4000, rng = Random.default_rng()) -> DataFrame

Draws from the quadratic approximation, one column per parameter element, as
rethinking's `extract.samples(m, n = draws)`.
"""
function posterior_df(q::TuringQuap; draws::Integer = 4000, rng = Random.default_rng())
    d = distr(q)
    X = length(q.mode) == 1 ? reshape(rand(rng, d, draws), draws, 1) : permutedims(rand(rng, d, draws))
    DataFrame(X, q.names)
end

"""
    quap_summary(q::TuringQuap) -> DataFrame

Mode, standard deviation and 89% interval of each parameter, as rethinking's
`precis()` of a `quap()` result.
"""
function quap_summary(q::TuringQuap)
    sd = sqrt.(max.(0, [q.vcov[i, i] for i in eachindex(q.names)]))
    z = quantile(Normal(), 0.945)
    DataFrame(parameters = q.names, mean = q.mode, sd = sd,
        var"5.5%" = q.mode .- z .* sd, var"94.5%" = q.mode .+ z .* sd)
end

function Base.show(io::IO, ::MIME"text/plain", q::TuringQuap)
    println(io, "Quadratic approximation", q.converged ? "" : " (optimizer did not converge)")
    show(io, MIME"text/plain"(), quap_summary(q); summary = false, eltypes = false)
end

"""
    pointwise_loglik(model, q::TuringQuap; draws = 4000, rng = Random.default_rng())
        -> Matrix{Float64}

The pointwise log likelihood, draws × observations, for `draws` draws from the
quadratic approximation `q` (as `posterior_df(q; draws, rng)`), as rethinking's
`WAIC` and `PSIS` of a `quap` fit. The result can be passed to `compare_models`,
`psisloo` and `waic`.
"""
function pointwise_loglik(model::DynamicPPL.Model, q::TuringQuap; draws::Integer = 4000,
        rng = Random.default_rng())
    X = Matrix(posterior_df(q; draws, rng))
    ns = turing_names(q.template)
    # Turing finds the parameters of a chain through this mapping
    info = (varname_to_symbol = Dict(zip(turing_varnames(q.template), ns)),)
    pointwise_loglik(model, Chains(X, ns; info))
end

# Turing's names of the parameter elements: "b[1]", "S[1, 2]".
turing_names(θ::NamedTuple) =
    reduce(vcat, [v isa Real ? [Symbol(k)] :
        [Symbol(string(k), "[", join(Tuple(i), ", "), "]") for i in vec(CartesianIndices(v))]
        for (k, v) in pairs(θ)]; init = Symbol[])

# The VarNames of the parameter elements, in the order of `turing_names`.
function turing_varnames(θ::NamedTuple)
    APPL = DynamicPPL.AbstractPPL
    reduce(vcat, [v isa Real ? [APPL.VarName{k}()] :
        [APPL.VarName{k}(APPL.Index(Tuple(i), NamedTuple())) for i in vec(CartesianIndices(v))]
        for (k, v) in pairs(θ)]; init = APPL.VarName[])
end
