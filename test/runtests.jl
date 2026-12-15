using StatisticalRethinkingTuringPlutoSupport
using CmdStan
using Test

@testset "StatisticalRethinkingTuringPlutoSupport" begin
    # The re-exported StatisticalRethinking.jl, and both CmdStan extensions
    @test isdefined(@__MODULE__, :model_summary) && isdefined(@__MODULE__, :binomial_logit_lpmf)
    @test Base.get_extension(StatisticalRethinking, :CmdStanExt) !== nothing
    @test Base.get_extension(StatisticalRethinkingTuringPlutoSupport, :CmdStanExt) !== nothing
    @test isfile(sr_datadir("Howell1.csv"))
    include(joinpath(@__DIR__, "test_turing.jl"))
end
