### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["lecture"]
#> title = "4. Writing fast code"
#> description = "How Julia compiles your code, benchmarking, type stability, and profiling."
#> date = "2026-12-08"
#> order = "4"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# ╔═╡ 1fa1e340-e4c0-11f1-91a7-1737fbb950c1
using PlutoUI, PlutoTeachingTools

# ╔═╡ 1fa2470e-e4c0-11f1-8f9b-f9144c03df59
using BenchmarkTools, ProfileCanvas

# ╔═╡ 1fa153e4-e4c0-11f1-8b3e-e3dfd41db288
md"""
# 4. Writing fast code

How Julia turns your code into machine code, how to measure performance with benchmarks and profiles, and the most common reasons why code is slow: type instabilities, global variables, allocations and memory layout.
"""

# ╔═╡ 1fa246b4-e4c0-11f1-be30-d330fb5c7ac6
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ 1fa246e6-e4c0-11f1-8f22-9f36c76d9e65
ChooseDisplayMode()

# ╔═╡ 1fa2476a-e4c0-11f1-91e7-8763d99119ec
md"""
## How Julia runs your code

Julia is compiled *just ahead of time*. The first time you call a function with a new combination of **argument types**, Julia

1. **lowers** your code to a simpler form,
2. runs **type inference** to work out the type of every variable,
3. generates **LLVM IR** and then **native machine code**, specialized for exactly those argument types,
4. caches the result. Later calls with the same types go straight to the machine code.

This is why the first call of a function is slow (it includes compilation) and the following calls are fast.

!!! note "Key idea"
    If type inference can determine the types of all variables, Julia generates code that is as fast as C.
    If it cannot, Julia must check types at run time, which is much slower.

You can look at every stage yourself with `@code_lowered`, `@code_typed`, `@code_warntype`, `@code_llvm` and `@code_native`.
"""

# ╔═╡ 1fa24798-e4c0-11f1-af07-6b449fe004fe
function mysum(X)
    acc = 0
    for x in X
        acc += x
    end
    return acc
end

# ╔═╡ 1fa247ae-e4c0-11f1-961e-ddfe49b9a831
@code_typed mysum([1, 2, 3])

# ╔═╡ 1fa247c2-e4c0-11f1-92b0-0f77e9d4aa78
@code_typed mysum([1.0, 2.0, 3.0])

# ╔═╡ 1fa2481c-e4c0-11f1-b72f-5fe1c1a879de
md"""
The same source code gives two different compiled methods. For a `Vector{Int}` everything is an `Int`.
For a `Vector{Float64}` the accumulator starts as the integer `0` and becomes a `Float64` in the loop,
so the compiler infers `Union{Float64, Int64}` for `acc`. We come back to this under *type stability*.

## Benchmarking

!!! note
    1. Premature optimization is the root of all evil.
    2. If you don't measure, you won't improve.

[BenchmarkTools.jl](https://github.com/JuliaCI/BenchmarkTools.jl) runs your code many times and reports statistics:

- `@btime expr` prints the minimum time and the allocations,
- `@benchmark expr` shows the full distribution,
- `@belapsed expr` returns the minimum time in seconds, for use in your own code.

Interpolate global variables into the benchmark with `$`, for example `@benchmark mysum($data)`.
Otherwise you also measure the cost of accessing a global variable.
"""

# ╔═╡ 1fa24830-e4c0-11f1-837f-0f6aae8ef0c7
data = rand(10^5);

# ╔═╡ 1fa24844-e4c0-11f1-b658-99842502c1a6
@benchmark mysum($data) seconds = 1

# ╔═╡ 1fa24862-e4c0-11f1-83a8-db8e470cc4d9
md"""
### Caveats of micro-benchmarks

Benchmarking very cheap expressions is hard. Compare three ways of timing `sin(a) + b`:
"""

# ╔═╡ 1fa24876-e4c0-11f1-9b24-8541bfaf6502
begin
    a = 3.0
    b = 4.0
end;

# ╔═╡ 1fa248b2-e4c0-11f1-91a8-c36a7229b9c1
let
    t_global = @belapsed sin(a) + b seconds = 1
    t_interp = @belapsed sin($a) + $b seconds = 1
    t_ref = @belapsed sin($(Ref(a))[]) + $(Ref(b))[] seconds = 1
    ns(t) = string(round(t * 1e9; digits = 2), " ns")
    md"""
    | Expression | Minimum time |
    |---|---|
    | `sin(a) + b` (globals) | $(ns(t_global)) |
    | `sin($a) + $b` (interpolated) | $(ns(t_interp)) |
    | `sin($(Ref(a))[]) + $(Ref(b))[]` (hidden behind a `Ref`) | $(ns(t_ref)) |
    """
end

# ╔═╡ 1fa248ee-e4c0-11f1-bef1-8b6fa7ac7dd9
md"""
- With globals we mostly measure the global variable lookup.
- Interpolated values are compile-time constants for the benchmark. The compiler is allowed to compute `sin(3.0) + 4.0` once, at compile time (*constant folding*), and then the benchmark measures nothing.
- Hiding the values behind a `Ref` makes sure the actual computation is measured.

!!! warning
    Be suspicious of benchmarks that take less than a nanosecond, or whose time does not grow with the problem size.

For functions that modify their input, such as `sort!`, use a fresh input for every evaluation:
`@benchmark sort!(v) setup=(v = rand(1024)) evals=1`.

## Going fast nowhere

A simple function that counts to `N`. How fast is it?
"""

# ╔═╡ 1fa2490c-e4c0-11f1-9e20-c51fb1dee2c7
function count_up(N)
    acc = 0
    for i in 1:N
        acc += 1
    end
    return acc
end

# ╔═╡ 1fa2493e-e4c0-11f1-b324-a17ea94963bc
let
    t_small = @belapsed count_up($(Ref(10))[]) seconds = 1
    t_large = @belapsed count_up($(Ref(10^9))[]) seconds = 1
    md"""
    | `N` | Minimum time |
    |---|---|
    | 10 | $(round(t_small * 1e9; digits = 2)) ns |
    | 1 000 000 000 | $(round(t_large * 1e9; digits = 2)) ns |

    Counting to a billion takes as long as counting to ten? That would be a CPU running at many PHz.
    """
end

# ╔═╡ 1fa24952-e4c0-11f1-9179-af1cfef05189
md"""
Let's look at the code that actually runs:
"""

# ╔═╡ 1fa24970-e4c0-11f1-81f7-5f51a6bbfa0e
with_terminal() do
    @code_llvm debuginfo = :none count_up(10)
end

# ╔═╡ 1fa249a2-e4c0-11f1-a150-cfc40007a625
md"""
!!! note "Conclusion"
    There is no loop left. LLVM recognized that the loop computes `acc = N` (for `N > 0`) and replaced it.
    Our benchmark measured a constant-time function, not a billion additions.

    Always check that you measure what you think you measure. Reading `@code_llvm` or `@code_native` output is a useful skill,
    even if you only skim it for loops (`br` instructions) and vector instructions (`<4 x double>`).

## Type stability

A function is **type-stable** if the types of all its variables, and of its return value, follow from the types of its arguments.
`@code_warntype` shows the inferred types; problems are shown in red (`Union{…}` in yellow is often fine, `Any` is bad).
"""

# ╔═╡ 1fa249b6-e4c0-11f1-b19e-53a2975088e2
with_terminal() do
    @code_warntype mysum(data)
end

# ╔═╡ 1fa249de-e4c0-11f1-a1e0-b7cb6059b7cf
md"""
The fix is to start with a zero of the right type: `acc = zero(eltype(X))`. You will do this in the exercise.

### Global variables

The most common type instability is using a non-constant global variable inside a function.
Its value, and therefore its type, can change at any time, so the compiler cannot assume anything about it.
"""

# ╔═╡ 1fa24a42-e4c0-11f1-bd65-9f11653fc0ee
begin
    scale = 2.0          # non-constant global
    const SCALE = 2.0    # constant global

    function sum_scaled_global(xs)
        acc = 0.0
        for x in xs
            acc += x * scale
        end
        return acc
    end

    function sum_scaled_const(xs)
        acc = 0.0
        for x in xs
            acc += x * SCALE
        end
        return acc
    end

    function sum_scaled_arg(xs, s)
        acc = 0.0
        for x in xs
            acc += x * s
        end
        return acc
    end
end;

# ╔═╡ 1fa24a74-e4c0-11f1-bcf0-597b3224f2db
let
    t1 = @belapsed sum_scaled_global($data) seconds = 1
    t2 = @belapsed sum_scaled_const($data) seconds = 1
    t3 = @belapsed sum_scaled_arg($data, $scale) seconds = 1
    ms(t) = string(round(t * 1e3; digits = 3), " ms")
    md"""
    | Version | Time | Slowdown |
    |---|---|---|
    | non-constant global `scale` | $(ms(t1)) | $(round(t1 / t3; digits = 1))× |
    | `const SCALE` | $(ms(t2)) | $(round(t2 / t3; digits = 1))× |
    | passed as an argument | $(ms(t3)) | 1× |
    """
end

# ╔═╡ 1fa24ab0-e4c0-11f1-be9e-ef138bc33b7c
md"""
!!! tip "Tools"
    - `@code_warntype f(args...)`: one function at a time.
    - [JET.jl](https://github.com/aviatesk/JET.jl): `@report_opt f(args...)` finds type instabilities in all called functions.
    - [Cthulhu.jl](https://github.com/JuliaDebug/Cthulhu.jl): `@descend f(args...)` lets you walk through inferred code interactively.

## Memory: allocations and layout

### Column-major storage

Julia stores matrices **column by column** (like Fortran, unlike C and NumPy).
`A[1,1], A[2,1], A[3,1]` are next to each other in memory, `A[1,1], A[1,2]` are not.
The CPU loads memory in cache lines of 64 bytes, so the **inner loop should run over the first index**.
"""

# ╔═╡ 1fa24af6-e4c0-11f1-82d0-45583b11b405
begin
    function matadd_rows!(C, A, B)
        m, n = size(A)
        for i in 1:m          # outer loop over rows
            for j in 1:n      # inner loop jumps between columns
                C[i, j] = A[i, j] + B[i, j]
            end
        end
        return C
    end

    function matadd_cols!(C, A, B)
        m, n = size(A)
        for j in 1:n          # outer loop over columns
            for i in 1:m      # inner loop walks through memory
                C[i, j] = A[i, j] + B[i, j]
            end
        end
        return C
    end
end;

# ╔═╡ 1fa24b28-e4c0-11f1-a3af-3bdd435ccff3
let
    n = 2000
    A, B, C = rand(n, n), rand(n, n), zeros(n, n)
    t_rows = @belapsed matadd_rows!($C, $A, $B) seconds = 1
    t_cols = @belapsed matadd_cols!($C, $A, $B) seconds = 1
    md"""
    | Loop order (n = $n) | Time |
    |---|---|
    | row by row (`matadd_rows!`) | $(round(t_rows * 1e3; digits = 2)) ms |
    | column by column (`matadd_cols!`) | $(round(t_cols * 1e3; digits = 2)) ms |
    """
end

# ╔═╡ 1fa24b46-e4c0-11f1-94f8-c9a87887d690
md"""
### Allocations

Creating a new array allocates memory, and the garbage collector later has to free it.
In hot loops, write into **pre-allocated** arrays with in-place operations (`.=`, functions ending in `!`).
"""

# ╔═╡ 1fa24b70-e4c0-11f1-833c-1d684634e6b1
let
    x, y = rand(1000), rand(1000)
    z = similar(x)
    md"""
    | Expression | Bytes allocated |
    |---|---|
    | `z = x .+ y` (new array) | $(@ballocated $x .+ $y) |
    | `z .= x .+ y` (in place) | $(@ballocated $z .= $x .+ $y) |
    """
end

# ╔═╡ 1fa24b96-e4c0-11f1-aad5-a36a54b02b1f
md"""
## Profiling

Benchmarks tell you *how fast* something is, a profiler tells you *where the time goes*.
Julia's profiler is a **sampling** profiler: every millisecond it records the call stack of the running code.

`@profview` (from [ProfileCanvas.jl](https://github.com/pfitzseb/ProfileCanvas.jl); built into the VS Code Julia extension) shows the result as a flame graph:
the width of a bar is the share of samples spent in that function, bars below a function are the functions it calls.
Click on a bar to zoom in.
"""

# ╔═╡ 1fa24bc8-e4c0-11f1-a67d-e528de65b4ad
function profile_test(n)
    for i in 1:n
        A = randn(100, 100, 20)
        m = maximum(A)
        Am = mapslices(sum, A; dims = 2)
        B = A[:, :, 5]
        Bsort = mapslices(sort, B; dims = 1)
        b = rand(100)
        C = B .* b
    end
end

# ╔═╡ 1fa24be6-e4c0-11f1-a160-e3eee4964f03
begin
    profile_test(1)  # run once so that compilation does not show up in the profile
    @profview profile_test(20)
end

# ╔═╡ 1fa29a56-e4c0-11f1-a494-bb30970c604f
md"""
!!! tip
    - Run the code once before profiling, otherwise you profile the compiler.
    - `@profview_allocs f()` shows **where memory is allocated** instead of where time is spent.
    - Profile a realistic workload, not a micro-benchmark.

## Performance checklist

1. **Measure first.** Profile to find the hot spots, benchmark them with BenchmarkTools.
2. **Put performance-critical code in functions**, not in global scope.
3. **Avoid non-constant global variables.** Pass values as arguments or declare them `const`.
4. **Write type-stable code.** Check with `@code_warntype` or JET.jl. Initialise accumulators with `zero(T)` / `one(T)`.
5. **Use concrete types in struct fields** (`x::Float64` or a type parameter, not `x::Real` or no type).
6. **Avoid unnecessary allocations.** Pre-allocate outputs, use in-place operations (`.=`, `mul!`), use views (`@views`) for slices.
7. **Access arrays in memory order**: the inner loop over the first index.

More in the [Performance Tips](https://docs.julialang.org/en/v1/manual/performance-tips/) of the Julia manual.
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
BenchmarkTools = "6e4b80f9-dd63-53aa-95a3-0cdb28fa8baf"
PlutoTeachingTools = "661c6b06-c737-4d37-b85c-46df65de6f69"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
ProfileCanvas = "efd6af41-a80b-495e-886c-e51b0c7d77a3"

[compat]
BenchmarkTools = "~1.8.0"
PlutoTeachingTools = "~0.5.0"
PlutoUI = "~0.7.83"
ProfileCanvas = "~0.1.7"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.4"
manifest_format = "2.1"
project_hash = "b1f621701bfd2f3c0480da14d5c01b03e5d0bfdd"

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

[[deps.LibGit2]]
deps = ["LibGit2_jll", "NetworkOptions", "Printf", "SHA"]
uuid = "76f85450-5226-5b5a-8eaa-529ad045b433"
version = "1.11.0"

[[deps.LibGit2_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "LibSSH2_jll", "Libdl", "OpenSSL_jll", "PCRE2_jll", "Zlib_jll"]
uuid = "e37daf67-58a4-590a-8e99-b0245dd2ffc5"
version = "1.9.7+0"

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

[[deps.PCRE2_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "efcefdf7-47ab-520b-bdef-62a2eaa19f15"
version = "10.47.0+0"

[[deps.Parsers]]
deps = ["Dates", "PrecompileTools"]
git-tree-sha1 = "e5ae52d1f4f19a9591d615cb0f1ef8d415b40933"
registries = "General"
uuid = "69de0a69-1ddd-5017-9359-2bf0b02dc9f0"
version = "3.0.6"

[[deps.Pkg]]
deps = ["Artifacts", "Dates", "Downloads", "FileWatching", "LibGit2", "Libdl", "Logging", "Markdown", "Printf", "Random", "SHA", "TOML", "Tar", "UUIDs", "Zstd_jll", "p7zip_jll"]
uuid = "44cfe95a-1eb2-52ea-b672-e2afdf69b78f"
version = "1.13.0"
weakdeps = ["REPL"]

    [deps.Pkg.extensions]
    REPLExt = "REPL"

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

[[deps.ProfileCanvas]]
deps = ["Base64", "JSON", "Pkg", "Profile", "REPL"]
git-tree-sha1 = "990016fb1508b0726a70039f39569720d054c78d"
registries = "General"
uuid = "efd6af41-a80b-495e-886c-e51b0c7d77a3"
version = "0.1.7"

[[deps.REPL]]
deps = ["Base64", "Dates", "FileWatching", "InteractiveUtils", "JuliaSyntaxHighlighting", "Markdown", "Sockets", "StyledStrings", "Unicode"]
uuid = "3fa0cd96-eef1-5676-8a61-b3b8758bbffb"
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

[[deps.Sockets]]
uuid = "6462fe0b-24de-5631-8697-dd941f90decc"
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

[[deps.Tar]]
deps = ["ArgTools", "SHA"]
uuid = "a4e569a6-e804-4fa4-b0f3-eef7a1d5b13e"
version = "1.10.0"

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

[[deps.p7zip_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "3f19e933-33d8-53b3-aaab-bd5110c3b7a0"
version = "17.8.5+0"

[registries.General]
url = "https://github.com/JuliaRegistries/General.git"
uuid = "23338594-aafe-5451-b93e-139f81909106"
"""

# ╔═╡ Cell order:
# ╟─1fa153e4-e4c0-11f1-8b3e-e3dfd41db288
# ╠═1fa1e340-e4c0-11f1-91a7-1737fbb950c1
# ╟─1fa246b4-e4c0-11f1-be30-d330fb5c7ac6
# ╟─1fa246e6-e4c0-11f1-8f22-9f36c76d9e65
# ╠═1fa2470e-e4c0-11f1-8f9b-f9144c03df59
# ╟─1fa2476a-e4c0-11f1-91e7-8763d99119ec
# ╠═1fa24798-e4c0-11f1-af07-6b449fe004fe
# ╠═1fa247ae-e4c0-11f1-961e-ddfe49b9a831
# ╠═1fa247c2-e4c0-11f1-92b0-0f77e9d4aa78
# ╟─1fa2481c-e4c0-11f1-b72f-5fe1c1a879de
# ╠═1fa24830-e4c0-11f1-837f-0f6aae8ef0c7
# ╠═1fa24844-e4c0-11f1-b658-99842502c1a6
# ╟─1fa24862-e4c0-11f1-83a8-db8e470cc4d9
# ╠═1fa24876-e4c0-11f1-9b24-8541bfaf6502
# ╟─1fa248b2-e4c0-11f1-91a8-c36a7229b9c1
# ╟─1fa248ee-e4c0-11f1-bef1-8b6fa7ac7dd9
# ╠═1fa2490c-e4c0-11f1-9e20-c51fb1dee2c7
# ╟─1fa2493e-e4c0-11f1-b324-a17ea94963bc
# ╟─1fa24952-e4c0-11f1-9179-af1cfef05189
# ╠═1fa24970-e4c0-11f1-81f7-5f51a6bbfa0e
# ╟─1fa249a2-e4c0-11f1-a150-cfc40007a625
# ╠═1fa249b6-e4c0-11f1-b19e-53a2975088e2
# ╟─1fa249de-e4c0-11f1-a1e0-b7cb6059b7cf
# ╠═1fa24a42-e4c0-11f1-bd65-9f11653fc0ee
# ╟─1fa24a74-e4c0-11f1-bcf0-597b3224f2db
# ╟─1fa24ab0-e4c0-11f1-be9e-ef138bc33b7c
# ╠═1fa24af6-e4c0-11f1-82d0-45583b11b405
# ╟─1fa24b28-e4c0-11f1-a3af-3bdd435ccff3
# ╟─1fa24b46-e4c0-11f1-94f8-c9a87887d690
# ╟─1fa24b70-e4c0-11f1-833c-1d684634e6b1
# ╟─1fa24b96-e4c0-11f1-aad5-a36a54b02b1f
# ╠═1fa24bc8-e4c0-11f1-a67d-e528de65b4ad
# ╠═1fa24be6-e4c0-11f1-a160-e3eee4964f03
# ╟─1fa29a56-e4c0-11f1-a494-bb30970c604f
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
