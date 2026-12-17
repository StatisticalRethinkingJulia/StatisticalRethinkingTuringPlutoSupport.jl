# Example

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
