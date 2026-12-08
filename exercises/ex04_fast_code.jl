### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["exercise"]
#> title = "Exercise 4: Writing fast code"
#> description = "Find and fix type instabilities, then benchmark the difference."
#> date = "2026-12-08"
#> order = "4"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# ╔═╡ 211c0b2e-e4c0-11f1-854c-e78d9ca2f1f5
using PlutoUI, PlutoTeachingTools

# ╔═╡ 211c81b2-e4c0-11f1-99a7-313e35527141
using BenchmarkTools

# ╔═╡ 211b76a0-e4c0-11f1-93d9-d7296183b95a
md"""
# Exercise 4: Writing fast code

A function is *type-stable* if the compiler can determine the types of all local variables and of the return value
from the types of the inputs alone. Type-unstable code forces Julia to check types at run time, which is slow.

In this exercise you find and fix type instabilities, and (bonus) make a matrix loop cache-friendly.
Each part has a check cell that tells you when your solution is correct.
"""

# ╔═╡ 73a97334-f322-11f1-a66b-513480453b62
begin
	# Helpers for the checker messages below.
	as_code(x) = Markdown.Code(string(x))
	error_md(err, lead) = Markdown.MD([
		Markdown.parse(lead).content;
		# Pluto shows types as Main.var"workspace#4".Paper; drop that prefix
		Markdown.Code("", replace(sprint(showerror, err), r"Main\.var\"workspace#\d+\"\." => ""))
	])
	error_feedback(err, lead) = keep_working(error_md(err, lead))
end

# ╔═╡ 211c8144-e4c0-11f1-bcda-1d8936c1f386
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ 211c818a-e4c0-11f1-9f11-097c21c47656
ChooseDisplayMode()

# ╔═╡ 211c81da-e4c0-11f1-bdaa-1928c130809b
md"""
## Warm-up: spot the difference

`baz` returns a different type depending on a random number; `bar` always returns a `Float64`.
`Base.return_types` shows what the compiler infers for the return value.
"""

# ╔═╡ 211c8216-e4c0-11f1-ae09-3382bcf9b846
function baz()
    s = rand()
    if s > 2 / 3
        return 0.666667   # Float64
    elseif s > 1 / 3
        return 1 // 3     # Rational{Int64}
    else
        return 0          # Int64
    end
end

# ╔═╡ 211c8248-e4c0-11f1-ba46-17e6141ffc6e
function bar()
    s = rand()
    if s > 2 / 3
        return 0.666667
    elseif s > 1 / 3
        return 0.333333
    else
        return 0.0
    end
end

# ╔═╡ 211c825a-e4c0-11f1-a0c3-27f7d609af6b
Base.return_types(baz), Base.return_types(bar)

# ╔═╡ 211c8284-e4c0-11f1-8a81-2f76aefc5f96
let
    t_baz = @belapsed baz() seconds = 0.5
    t_bar = @belapsed bar() seconds = 0.5
    md"""
    | Function | Inferred return type | Time |
    |---|---|---|
    | `baz` | $(only(Base.return_types(baz))) | $(round(t_baz * 1e9; digits = 1)) ns |
    | `bar` | $(only(Base.return_types(bar))) | $(round(t_bar * 1e9; digits = 1)) ns |
    """
end

# ╔═╡ 211c82b6-e4c0-11f1-9f6c-199cc91cff28
md"""
## Part 1: Fixing `my_sum`

`my_sum` is type-unstable: the accumulator `output` starts as the integer `0`,
but for an array of `Float64` it becomes a `Float64` in the loop.

1. Look at the output of `@code_warntype` below. Which variable is not a concrete type?
2. Write a fixed version called `my_sum2`. Start the accumulator with `zero(eltype(A))`,
   the zero of the element type of `A`.
3. Optional: compare both with `@benchmark my_sum($x)` and `@benchmark my_sum2($x)` for `x = rand(10^6)`.
"""

# ╔═╡ 211c82de-e4c0-11f1-afea-5ba755bd6874
function my_sum(A)
    output = 0
    for x in A
        output += x
    end
    return output
end

# ╔═╡ 211c82fe-e4c0-11f1-8269-1777abbf8997
with_terminal() do
    @code_warntype my_sum(rand(10))
end

# ╔═╡ 211c8310-e4c0-11f1-a9a8-45b4f0758ef5
# Write my_sum2 here

# ╔═╡ 211c836a-e4c0-11f1-8bf8-a7c2a1ae1c88
let
    if !@isdefined(my_sum2)
        func_not_defined(:my_sum2)
    else
        try
            A = rand(100)
            result = my_sum2(A)
            result32 = my_sum2(rand(Float32, 100))
            if !(result ≈ sum(A))
                keep_working(md"`my_sum2(A)` should give the same result as `sum(A)`.")
            elseif !(result isa Float64)
                keep_working(md"`my_sum2` should return a `Float64` for a `Vector{Float64}`, but returned a $(as_code(typeof(result))). Check how you initialise the accumulator.")
            elseif !(result32 isa Float32)
                keep_working(md"`my_sum2` should return a `Float32` for a `Vector{Float32}`, but returned a $(as_code(typeof(result32))). Use `zero(eltype(A))` instead of a fixed `0.0`.")
            elseif Base.return_types(my_sum2, (Vector{Float64},)) != [Float64]
                keep_working(md"`my_sum2` gives the right answer, but the compiler still cannot infer a `Float64` return type. Check `@code_warntype my_sum2(rand(10))`.")
            else
                correct()
            end
        catch e
            error_feedback(e, "Your function threw an error:")
        end
    end
end

# ╔═╡ 211c83a6-e4c0-11f1-84b7-79c5fd90814f
answer_box(hint(md"""
```julia
function my_sum2(A)
    output = zero(eltype(A))   # Float64 for a Vector{Float64}, Float32 for a Vector{Float32}, …
    for x in A
        output += x
    end
    return output
end
```

`@code_warntype my_sum(rand(10))` shows `output::Union{Float64, Int64}`.
After the fix, `output` is inferred as `Float64`.
"""))

# ╔═╡ 211c8400-e4c0-11f1-9ef9-1badd2570866
md"""
## Part 2: Newton's square root

Newton's method computes ``\sqrt{x}`` by repeating ``y \leftarrow \frac{1}{2}\left(y + \frac{x}{y}\right)``.
The function below has the same bug as `my_sum`: `output` starts as the integer `1`, whatever the type of `x`.

```julia
function my_sqrt(x)
    output = 1
    for i in 1:1000
        output = 0.5 * (output + x / output)
    end
    output
end
```

Write a type-stable `my_sqrt(x)` such that `my_sqrt(2.0) ≈ sqrt(2.0)` and `my_sqrt(2.0f0)` returns a `Float32`.

!!! hint
    There is a second, more hidden problem: `0.5` is a `Float64` literal. What is the type of `0.5 * 1.0f0`?
"""

# ╔═╡ 211c8414-e4c0-11f1-bfdf-b75da7e2aa3a
# Write my_sqrt here

# ╔═╡ 211c8466-e4c0-11f1-b614-c594f588a19a
let
    if !@isdefined(my_sqrt)
        func_not_defined(:my_sqrt)
    else
        try
            r64 = my_sqrt(2.0)
            r32 = my_sqrt(2.0f0)
            if !(r64 ≈ sqrt(2.0))
                keep_working(md"`my_sqrt(2.0)` should be approximately `sqrt(2.0)`.")
            elseif !(r32 isa Float32)
                keep_working(md"`my_sqrt(2.0f0)` should return a `Float32`, not a $(as_code(typeof(r32))).")
            elseif Base.return_types(my_sqrt, (Float64,)) != [Float64] || Base.return_types(my_sqrt, (Float32,)) != [Float32]
                keep_working(md"The result has the right type, but the compiler cannot infer it. Check `@code_warntype my_sqrt(2.0)`.")
            else
                correct()
            end
        catch e
            error_feedback(e, "Your function threw an error:")
        end
    end
end

# ╔═╡ 211c84a0-e4c0-11f1-9a45-d9eb7dca7597
answer_box(hint(md"""
```julia
function my_sqrt(x)
    output = one(x)                       # same type as x
    for i in 1:1000
        output = (output + x / output) / 2  # dividing by the integer 2 keeps the type
    end
    output
end
```

`one(x)` is the number one in the type of `x`. With `0.5 * (…)` a `Float32` input would be promoted to `Float64`.
"""))

# ╔═╡ 211c84c6-e4c0-11f1-8247-eb96367fb4b2
md"""
## Bonus: Cache-friendly matrix sum

Julia stores matrices **column by column**: `A[1,1], A[2,1], A[3,1], …` are next to each other in memory.
`sum_rowfirst` walks through the matrix row by row, so each step of the inner loop jumps over a whole column.

Write `sum_colfirst(A)` that gives the same result but with the loops swapped:
the **outer** loop over the columns `j`, the **inner** loop over the rows `i`.
Then look at the timing table below.
"""

# ╔═╡ 211c84f8-e4c0-11f1-958b-ad34887d698c
function sum_rowfirst(A)
    acc = zero(eltype(A))
    m, n = size(A)
    for i in 1:m
        for j in 1:n
            acc += A[i, j]
        end
    end
    return acc
end

# ╔═╡ 211c850e-e4c0-11f1-bc27-af2198902147
# Write sum_colfirst here

# ╔═╡ 211c854a-e4c0-11f1-8610-771ca8adc863
let
    if !@isdefined(sum_colfirst)
        func_not_defined(:sum_colfirst)
    else
        try
            A = rand(50, 60)
            result = sum_colfirst(A)
            if !(result ≈ sum(A))
                keep_working(md"`sum_colfirst(A)` should give the same result as `sum(A)`.")
            else
                correct()
            end
        catch e
            error_feedback(e, "Your function threw an error:")
        end
    end
end

# ╔═╡ 211c8586-e4c0-11f1-a64f-0b219aa25d4f
let
    A = rand(2000, 2000)
    t_row = @belapsed sum_rowfirst($A) seconds = 1
    t_col = try
        @isdefined(sum_colfirst) ? @belapsed(sum_colfirst($A), seconds = 1) : NaN
    catch
        NaN
    end
    md"""
    | Loop order | Time | Speedup |
    |---|---|---|
    | `sum_rowfirst` (inner loop over columns) | $(round(t_row * 1e3; digits = 2)) ms | 1× |
    | `sum_colfirst` (inner loop over rows) | $(round(t_col * 1e3; digits = 2)) ms | $(round(t_row / t_col; digits = 1))× |
    """
end

# ╔═╡ 211cdb80-e4c0-11f1-ac91-ddb6911fc67d
answer_box(hint(md"""
```julia
function sum_colfirst(A)
    acc = zero(eltype(A))
    m, n = size(A)
    for j in 1:n
        for i in 1:m
            acc += A[i, j]
        end
    end
    return acc
end
```

The inner loop now reads `A[1,j], A[2,j], …, A[m,j]`, which are next to each other in memory.
The CPU loads them in cache lines of 64 bytes (8 `Float64` values) and can use SIMD instructions.
"""))

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
BenchmarkTools = "6e4b80f9-dd63-53aa-95a3-0cdb28fa8baf"
PlutoTeachingTools = "661c6b06-c737-4d37-b85c-46df65de6f69"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"

[compat]
BenchmarkTools = "~1.8.0"
PlutoTeachingTools = "~0.5.0"
PlutoUI = "~0.7.83"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.4"
manifest_format = "2.1"
project_hash = "002a67137c8fde2530431878036f156226a86dae"

[[deps.AbstractPlutoDingetjes]]
git-tree-sha1 = "e71ee7b4aa06b045259a7d6101e1cb45ad140bce"
registries = "General"
uuid = "6e696c72-6542-2067-7265-42206c756150"
version = "1.4.1"

[[deps.ArgTools]]
uuid = "0dad84c5-d112-42e6-8d28-ef12dabb789f"
version = "1.1.2"

[[deps.Artifacts]]
uuid = "56f22d72-fd6d-98f1-02f0-08ddc0907c33"
version = "1.11.0"

[[deps.Base64]]
uuid = "2a0f44e3-6c83-55bd-87e4-b1978d98bd5f"
version = "1.11.0"

[[deps.BenchmarkTools]]
deps = ["Compat", "JSON", "Logging", "PrecompileTools", "Printf", "Profile", "Statistics", "UUIDs"]
git-tree-sha1 = "9670d3febc2b6da60a0ae57846ba74670290653f"
registries = "General"
uuid = "6e4b80f9-dd63-53aa-95a3-0cdb28fa8baf"
version = "1.8.0"

[[deps.ColorTypes]]
deps = ["FixedPointNumbers", "Random"]
git-tree-sha1 = "af523e59de94de05b9b367a2ca4d63233aacd222"
registries = "General"
uuid = "3da002f7-5984-5a60-b8a6-cbb66c0b333f"
version = "0.12.5"
weakdeps = ["StyledStrings"]

    [deps.ColorTypes.extensions]
    StyledStringsExt = "StyledStrings"

[[deps.Compat]]
deps = ["TOML", "UUIDs"]
git-tree-sha1 = "9d8a54ce4b17aa5bdce0ea5c34bc5e7c340d16ad"
registries = "General"
uuid = "34da2185-b29b-5c13-b0c7-acf172513d20"
version = "4.18.1"
weakdeps = ["Dates", "LinearAlgebra"]

    [deps.Compat.extensions]
    CompatLinearAlgebraExt = "LinearAlgebra"

[[deps.CompilerSupportLibraries_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "e66e0078-7015-5450-92f7-15fbd957f2ae"
version = "1.5.5+2"

[[deps.Dates]]
deps = ["Printf"]
uuid = "ade2ca70-3891-5945-98fb-dc099432e06a"
version = "1.11.0"

[[deps.Downloads]]
deps = ["ArgTools", "FileWatching", "LibCURL", "NetworkOptions"]
uuid = "f43a241f-c20a-4ad4-852c-f6b1247861c6"
version = "1.7.0"

[[deps.FileWatching]]
uuid = "7b1f6079-737a-58dc-b8bc-7a2ca5c1b5ee"
version = "1.11.0"

[[deps.FixedPointNumbers]]
deps = ["Random", "Statistics"]
git-tree-sha1 = "59af96b98217c6ef4ae0dfe065ac7c20831d1a84"
registries = "General"
uuid = "53c48c17-4a7d-5ca2-90c5-79b7896eea93"
version = "0.8.6"

[[deps.Format]]
git-tree-sha1 = "9c68794ef81b08086aeb32eeaf33531668d5f5fc"
registries = "General"
uuid = "1fa38f19-a742-5d3f-a2b9-30dd87b9d5f8"
version = "1.3.7"

[[deps.Ghostscript_jll]]
deps = ["Artifacts", "JLLWrappers", "JpegTurbo_jll", "Libdl", "Zlib_jll"]
git-tree-sha1 = "38044a04637976140074d0b0621c1edf0eb531fd"
registries = "General"
uuid = "61579ee1-b43e-5ca0-a5da-69d92c66a64b"
version = "9.55.1+0"

[[deps.Hyperscript]]
deps = ["Test"]
git-tree-sha1 = "179267cfa5e712760cd43dcae385d7ea90cc25a4"
registries = "General"
uuid = "47d2ed2b-36de-50cf-bf87-49c2cf4b8b91"
version = "0.0.5"

[[deps.HypertextLiteral]]
deps = ["Tricks"]
git-tree-sha1 = "d1a86724f81bcd184a38fd284ce183ec067d71a0"
registries = "General"
uuid = "ac1192a8-f4b3-4bfe-ba22-af5b92cd3ab2"
version = "1.0.0"

[[deps.IOCapture]]
deps = ["Logging", "Random"]
git-tree-sha1 = "0ee181ec08df7d7c911901ea38baf16f755114dc"
registries = "General"
uuid = "b5f81e59-6552-4d32-b1f0-c071b021bf89"
version = "1.0.0"

[[deps.InteractiveUtils]]
deps = ["Markdown"]
uuid = "b77e0a4c-d291-57a0-90e8-8db25a27a240"
version = "1.11.0"

[[deps.JLLWrappers]]
deps = ["Artifacts", "Preferences"]
git-tree-sha1 = "7204148362dafe5fe6a273f855b8ccbe4df8173e"
registries = "General"
uuid = "692b3bcd-3c85-4b1f-b108-f13ce0eb3210"
version = "1.8.0"

[[deps.JSON]]
deps = ["Dates", "Logging", "Parsers", "PrecompileTools", "StructUtils", "UUIDs", "Unicode"]
git-tree-sha1 = "06d90f699285d055e34f0b014636a75a17ff2252"
registries = "General"
uuid = "682c06a0-de6a-54ab-a142-c8b1cf79cde6"
version = "1.13.4"

    [deps.JSON.extensions]
    JSONArrowExt = ["ArrowTypes"]
    JSONSerializationExt = ["Serialization"]

    [deps.JSON.weakdeps]
    ArrowTypes = "31f734f8-188a-4ce0-8406-c8a06bd891cd"
    Serialization = "9e88b42a-f829-5b0c-bbe9-9e923198166b"

[[deps.JpegTurbo_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e06b451acfb1c6fa5ea753b5042207226271f455"
registries = "General"
uuid = "aacddb02-875f-59d6-b918-886e6ef4fbf8"
version = "3.2.1+0"

[[deps.JuliaSyntaxHighlighting]]
deps = ["StyledStrings"]
uuid = "ac6e5ff7-fb65-4e79-a425-ec3bc9c03011"
version = "1.12.0"

[[deps.LaTeXStrings]]
git-tree-sha1 = "f88f3ccef05a6a72a0cf0ed417c8fd68530f4ab2"
registries = "General"
uuid = "b964fa9f-0449-5b57-a5c2-d3ea65f4040f"
version = "1.4.1"

[[deps.Latexify]]
deps = ["Format", "Ghostscript_jll", "InteractiveUtils", "LaTeXStrings", "MacroTools", "Markdown", "OrderedCollections", "Requires"]
git-tree-sha1 = "df7566479bd64f20bd16b09960145e70160ffb3b"
registries = "General"
uuid = "23fbe1c1-3f47-55db-b15f-69d7ec21a316"
version = "0.16.12"

    [deps.Latexify.extensions]
    DataFramesExt = "DataFrames"
    SparseArraysExt = "SparseArrays"
    SymEngineExt = "SymEngine"
    TectonicExt = "tectonic_jll"

    [deps.Latexify.weakdeps]
    DataFrames = "a93c6f00-e57d-5684-b7b6-d8193f3e46c0"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    SymEngine = "123dc426-2d89-5057-bbad-38513e3affd8"
    tectonic_jll = "d7dd28d6-a5e6-559c-9131-7eb760cdacc5"

[[deps.LibCURL]]
deps = ["LibCURL_jll", "MozillaCACerts_jll"]
uuid = "b27032c2-a3e7-50c8-80cd-2d36dbcbfd21"
version = "1.0.0"

[[deps.LibCURL_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "LibSSH2_jll", "Libdl", "OpenSSL_jll", "Zlib_jll", "Zstd_jll", "nghttp2_jll"]
uuid = "deac9b47-8bc7-5906-a0fe-35ac56dc84c0"
version = "8.22.0+0"

[[deps.LibSSH2_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl", "OpenSSL_jll", "Zlib_jll"]
uuid = "29816b5a-b9ab-546f-933c-edad1886dfa8"
version = "1.11.104+0"

[[deps.Libdl]]
uuid = "8f399da3-3557-5675-b5ff-fb832c97cbdb"
version = "1.11.0"

[[deps.LinearAlgebra]]
deps = ["Libdl", "OpenBLAS_jll", "libblastrampoline_jll"]
uuid = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
version = "1.13.0"

[[deps.Logging]]
uuid = "56ddb016-857b-54e1-b83d-db4d58db5568"
version = "1.11.0"

[[deps.MIMEs]]
git-tree-sha1 = "c64d943587f7187e751162b3b84445bbbd79f691"
registries = "General"
uuid = "6c6e2e6c-3030-632d-7369-2d6c69616d65"
version = "1.1.0"

[[deps.MacroTools]]
git-tree-sha1 = "1e0228a030642014fe5cfe68c2c0a818f9e3f522"
registries = "General"
uuid = "1914dd2f-81c6-5fcd-8719-6d5c9610ff09"
version = "0.5.16"

[[deps.Markdown]]
deps = ["Base64", "JuliaSyntaxHighlighting", "StyledStrings"]
uuid = "d6f4376e-aef5-505a-96c1-9c027394607a"
version = "1.11.0"

[[deps.MozillaCACerts_jll]]
uuid = "14a3606d-f60d-562e-9121-12d972cd8159"
version = "2026.11.5"

[[deps.NetworkOptions]]
uuid = "ca575930-c2e3-43a9-ace4-1e988b2c1908"
version = "1.3.0"

[[deps.OpenBLAS_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "4536629a-c528-5b80-bd46-f80d51c5b363"
version = "0.3.30+1"

[[deps.OpenSSL_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "458c3c95-2e84-50aa-8efc-19380b2a3a95"
version = "3.5.8+0"

[[deps.OrderedCollections]]
git-tree-sha1 = "b079a6affebde167dad8ffe0d670b53917fbcb68"
registries = "General"
uuid = "bac558e1-5e72-5ebc-8fee-abe8a469f55d"
version = "2.0.3"

[[deps.Parsers]]
deps = ["Dates", "PrecompileTools"]
git-tree-sha1 = "e5ae52d1f4f19a9591d615cb0f1ef8d415b40933"
registries = "General"
uuid = "69de0a69-1ddd-5017-9359-2bf0b02dc9f0"
version = "3.0.6"

[[deps.PlutoTeachingTools]]
deps = ["Downloads", "HypertextLiteral", "Latexify", "Markdown", "PlutoUI"]
git-tree-sha1 = "5d103af2482cccf2d9737c365a2d53af0597df95"
registries = "General"
uuid = "661c6b06-c737-4d37-b85c-46df65de6f69"
version = "0.5.0"

[[deps.PlutoUI]]
deps = ["AbstractPlutoDingetjes", "Base64", "ColorTypes", "Dates", "Downloads", "FixedPointNumbers", "Hyperscript", "HypertextLiteral", "IOCapture", "InteractiveUtils", "Logging", "MIMEs", "Markdown", "Random", "Reexport", "URIs", "UUIDs"]
git-tree-sha1 = "e189d0623e7ce9c37389bac17e80aac3b0302e75"
registries = "General"
uuid = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
version = "0.7.83"

[[deps.PrecompileTools]]
deps = ["Preferences"]
git-tree-sha1 = "1e697ad6f68af89cd3651bbe9b4a7b5d800adf5a"
registries = "General"
uuid = "aea7be01-6a6a-4083-8856-8a6e6704d82a"
version = "1.4.0"

[[deps.Preferences]]
deps = ["TOML"]
git-tree-sha1 = "aef1987d90dcc2e2cbd919ad10b2d25bcce4f418"
registries = "General"
uuid = "21216c6a-2e73-6563-6e65-726566657250"
version = "1.6.1"

[[deps.Printf]]
deps = ["Unicode"]
uuid = "de0858da-6303-5e67-8744-51eddeeeb8d7"
version = "1.11.0"

[[deps.Profile]]
deps = ["StyledStrings"]
uuid = "9abbd945-dff8-562f-b5e8-e1ebf5ef1b79"
version = "1.11.0"

[[deps.Random]]
deps = ["SHA"]
uuid = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
version = "1.11.0"

[[deps.Reexport]]
git-tree-sha1 = "45e428421666073eab6f2da5c9d310d99bb12f9b"
registries = "General"
uuid = "189a3867-3050-52da-a836-e630ba90ab69"
version = "1.2.2"

[[deps.Requires]]
deps = ["UUIDs"]
git-tree-sha1 = "62389eeff14780bfe55195b7204c0d8738436d64"
registries = "General"
uuid = "ae029012-a4dd-5104-9daa-d747884805df"
version = "1.3.1"

[[deps.SHA]]
uuid = "ea8e919c-243c-51af-8825-aaa63cd721ce"
version = "1.0.0"

[[deps.Serialization]]
uuid = "9e88b42a-f829-5b0c-bbe9-9e923198166b"
version = "1.11.0"

[[deps.Statistics]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "e2b53ce13a53367e96601081e33d34746b571bad"
registries = "General"
uuid = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"
version = "1.11.5"

    [deps.Statistics.extensions]
    SparseArraysExt = ["SparseArrays"]

    [deps.Statistics.weakdeps]
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"

[[deps.StructUtils]]
deps = ["Dates", "UUIDs"]
git-tree-sha1 = "d9cfc07e1d1a8985aa9d03870d642b5d7ab2cf33"
registries = "General"
uuid = "ec057cc2-7a8d-4b58-b3b3-92acb9f63b42"
version = "2.12.1"

    [deps.StructUtils.extensions]
    StructUtilsDBInterfaceExt = ["DBInterface", "Tables"]
    StructUtilsDataFramesExt = ["DataFrames"]
    StructUtilsLazilyInitializedFieldsExt = ["LazilyInitializedFields"]
    StructUtilsMeasurementsExt = ["Measurements"]
    StructUtilsStaticArraysCoreExt = ["StaticArraysCore"]
    StructUtilsTablesExt = ["Tables"]

    [deps.StructUtils.weakdeps]
    DBInterface = "a10d1c49-ce27-4219-8d33-6db1a4562965"
    DataFrames = "a93c6f00-e57d-5684-b7b6-d8193f3e46c0"
    LazilyInitializedFields = "0e77f7df-68c5-4e49-93ce-4cd80f5598bf"
    Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
    StaticArraysCore = "1e83bf80-4336-4d27-bf5d-d5a4f845583c"
    Tables = "bd369af6-aec1-5ad0-b16a-f7cc5008161c"

[[deps.StyledStrings]]
uuid = "f489334b-da3d-4c2e-b8f0-e476e12c162b"
version = "1.11.0"

[[deps.TOML]]
deps = ["Dates"]
uuid = "fa267f1f-6049-4f14-aa54-33bafae1ed76"
version = "1.0.3"

[[deps.Test]]
deps = ["InteractiveUtils", "Logging", "Random", "Serialization"]
uuid = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
version = "1.11.0"

[[deps.Tricks]]
git-tree-sha1 = "311349fd1c93a31f783f977a71e8b062a57d4101"
registries = "General"
uuid = "410a4b4d-49e4-4fbc-ab6d-cb71b17b3775"
version = "0.1.13"

[[deps.URIs]]
deps = ["Serialization"]
git-tree-sha1 = "eb3b85ca904a1d1647b15acc091b113b8874b648"
registries = "General"
uuid = "5c2747f8-b7ea-4ff2-ba2e-563bfd36b1d4"
version = "1.7.3"

[[deps.UUIDs]]
deps = ["Random", "SHA"]
uuid = "cf7118a7-6976-5b1a-9a39-7adc72f591a4"
version = "1.11.0"

[[deps.Unicode]]
uuid = "4ec0a83e-493e-50e2-b9ac-8f72acf5a8f5"
version = "1.11.0"

[[deps.Zlib_jll]]
deps = ["Libdl"]
uuid = "83775a58-1f1d-513f-b197-d71354ab007a"
version = "1.3.2+0"

[[deps.Zstd_jll]]
deps = ["CompilerSupportLibraries_jll", "Libdl"]
uuid = "3161d3a3-bdf6-5164-811a-617609db77b4"
version = "1.5.7+1"

[[deps.libblastrampoline_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "8e850b90-86db-534c-a0d3-1478176c7d93"
version = "5.15.0+0"

[[deps.nghttp2_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "8e850ede-7688-5339-a07c-302acd2aaf8d"
version = "1.70.0+0"

[registries.General]
url = "https://github.com/JuliaRegistries/General.git"
uuid = "23338594-aafe-5451-b93e-139f81909106"
"""

# ╔═╡ Cell order:
# ╟─211b76a0-e4c0-11f1-93d9-d7296183b95a
# ╠═211c0b2e-e4c0-11f1-854c-e78d9ca2f1f5
# ╟─73a97334-f322-11f1-a66b-513480453b62
# ╟─211c8144-e4c0-11f1-bcda-1d8936c1f386
# ╟─211c818a-e4c0-11f1-9f11-097c21c47656
# ╠═211c81b2-e4c0-11f1-99a7-313e35527141
# ╟─211c81da-e4c0-11f1-bdaa-1928c130809b
# ╠═211c8216-e4c0-11f1-ae09-3382bcf9b846
# ╠═211c8248-e4c0-11f1-ba46-17e6141ffc6e
# ╠═211c825a-e4c0-11f1-a0c3-27f7d609af6b
# ╟─211c8284-e4c0-11f1-8a81-2f76aefc5f96
# ╟─211c82b6-e4c0-11f1-9f6c-199cc91cff28
# ╠═211c82de-e4c0-11f1-afea-5ba755bd6874
# ╠═211c82fe-e4c0-11f1-8269-1777abbf8997
# ╠═211c8310-e4c0-11f1-a9a8-45b4f0758ef5
# ╟─211c836a-e4c0-11f1-8bf8-a7c2a1ae1c88
# ╟─211c83a6-e4c0-11f1-84b7-79c5fd90814f
# ╟─211c8400-e4c0-11f1-9ef9-1badd2570866
# ╠═211c8414-e4c0-11f1-bfdf-b75da7e2aa3a
# ╟─211c8466-e4c0-11f1-b614-c594f588a19a
# ╟─211c84a0-e4c0-11f1-9a45-d9eb7dca7597
# ╟─211c84c6-e4c0-11f1-8247-eb96367fb4b2
# ╠═211c84f8-e4c0-11f1-958b-ad34887d698c
# ╠═211c850e-e4c0-11f1-bc27-af2198902147
# ╟─211c854a-e4c0-11f1-8610-771ca8adc863
# ╟─211c8586-e4c0-11f1-a64f-0b219aa25d4f
# ╟─211cdb80-e4c0-11f1-ac91-ddb6911fc67d
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
