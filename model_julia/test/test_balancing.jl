# Csv round trip as in the C# unit test (https://github.com/thomsen67/GekkoTimeseries, /UnitTests/UnitTest1.cs, see _Test_Balance{i}(), {i} = 1, 2, ...)
# (output_true.csv), run balance_from_csv(), and compare output.csv with output_true.csv.
# Run with: julia test_balancing.jl
# Testing the Balancing module function balance_from_csv(), which calls the gras() function ported from C#.

using Test
include(joinpath(@__DIR__, "..", "modules", "Balancing.jl"))
using .Balancing

const input1_csv = """
dim1,dim2,value,weight,exo
a,a,10,,1
a,b,20,,
a,c,30,,
a,d,7,,
b,a,50,,
b,b,60,2,
b,c,70,,
b,d,17,,
c,a,90,,
c,b,80,,
c,c,70,0.5,
c,d,27,,
"""

const input2_csv = """
dim,element,value
dim1,a,87
dim1,b,147
dim1,c,287
dim2,a,160
dim2,b,170
dim2,c,140
dim2,d,51
"""

const constraints1_csv = """
constraint,dim1,dim2,coef
c1,a,a,-1
c1,a,b,1
c2,b,d,3
c2,c,d,2
"""

const constraints2_csv = """
constraint,value
c1,0
c2,12
"""

# The C# result (output.csv from Gekko).
const output_true_csv = """
dim1,dim2,value
a,a,10
a,b,10
a,c,21.820544161695331
a,d,45.179523397570179
b,a,41.619778265495732
b,b,56.688169198911531
b,c,48.332974090928502
b,d,0.35906315973120456
c,a,108.38022173450426
c,b,103.31184480876051
c,c,69.846481747376174
c,d,5.461405260403307
"""

"""Rows of trimmed fields, without empty lines."""
read_rows(file) = [String.(strip.(split(line, Balancing.separator[]))) for line in readlines(file) if !isempty(strip(line))]

@testset "GRAS via csv files" begin
  folder = mktempdir()
  file(name) = joinpath(folder, name)
  write(file("input1.csv"), input1_csv)
  write(file("input2.csv"), input2_csv)
  write(file("constraints1.csv"), constraints1_csv)
  write(file("constraints2.csv"), constraints2_csv)
  write(file("output_true.csv"), output_true_csv)

  options = OptimizeGRASOptions(tol=0.0001)   # the same as %tol in the C# test
  info = balance_from_csv(
    file("input1.csv"), file("input2.csv"), file("constraints1.csv"), file("constraints2.csv"), file("output.csv"), options,
  )
  @info "GRAS: status $(info.status), $(info.iterations) iterations, error $(info.error)$(newton_text(info))"
  @test info.status == EGrasStatus.Ok
  @test info.iterations > 0
  @test info.error < options.tol

  # Same header, same cells in the same order, same values within 1e-10
  rows = read_rows(file("output.csv"))
  rows_true = read_rows(file("output_true.csv"))
  @test rows[1] == rows_true[1]
  @test length(rows) == length(rows_true)
  n_dims = length(rows_true[1]) - 1
  for (row, row_true) in zip(rows[2:end], rows_true[2:end])
    @test row[1:n_dims] == row_true[1:n_dims]
    @test parse(Float64, row[end]) ≈ parse(Float64, row_true[end]) atol=1e-10
  end
end
