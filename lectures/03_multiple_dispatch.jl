### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["lecture"]
#> title = "3. Multiple dispatch"
#> description = "Julia's core paradigm: methods, abstract types, parametric types, and composable code."
#> date = "2026-12-08"
#> order = "3"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# ╔═╡ bb70c586-e4be-11f1-8c0a-ad8bb5e86826
using PlutoUI, PlutoTeachingTools

# ╔═╡ bb7128c8-e4be-11f1-8f96-4d4b6def6433
using Measurements, Unitful

# ╔═╡ bb7032c4-e4be-11f1-a3ae-c3a94a7b097f
md"""
# 3. Multiple dispatch

Julia's core paradigm: methods, abstract types, parametric types, and composable code.
"""

# ╔═╡ bb7125f0-e4be-11f1-82b1-b5717d439d52
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ bb71261e-e4be-11f1-b83a-f7204abc92b2
ChooseDisplayMode()

# ╔═╡ bb71265c-e4be-11f1-9b48-6316b16bfdee
md"""
## Functions and methods

In Julia, a **function** is a name (like `describe`) and a **method** is one implementation of it
for particular argument types. When you call a function, Julia picks the most specific method
for the types of **all** the arguments. This is called *multiple dispatch*.
"""

# ╔═╡ bb71268e-e4be-11f1-bbfe-2bd4c9420367
begin
	describe(x::Integer)       = "$(x) is an integer"
	describe(x::AbstractFloat) = "$(x) is a float"
	describe(x::Number)        = "$(x) is some other number"
	describe(x::String)        = "\"$(x)\" is a string"
	describe(x)                = "$(x) is something else"
end

# ╔═╡ bb7126c0-e4be-11f1-b4f4-736288ca541d
methods(describe)

# ╔═╡ bb7126d4-e4be-11f1-b932-7d2b93307c10
md"""
`@which` tells you which method a call will use. Can you guess what `describe(true)` returns?
"""

# ╔═╡ bb7126e8-e4be-11f1-b900-61f4d1fc48b9
@which describe(true)

# ╔═╡ bb71272e-e4be-11f1-a2d9-2f74a2058248
md"""
## The type hierarchy

Every value has a **concrete** type. Concrete types sit at the leaves of a tree of **abstract** types
rooted at `Any`. Abstract types cannot be instantiated; they exist to group types so you can write
one method for many of them.

```
Any
 ├── Number
 │    ├── Real
 │    │    ├── Integer        ── Int64, Int32, Bool, …
 │    │    └── AbstractFloat  ── Float64, Float32, …
 │    └── Complex
 └── AbstractString           ── String, …
```

`Bool <: Integer`, which is why `describe(true)` picked the `Integer` method.
"""

# ╔═╡ bb712742-e4be-11f1-be05-45689ef079e3
typeof(true), supertypes(Bool), Bool <: Number, String <: Number

# ╔═╡ bb71276a-e4be-11f1-8e5c-4b7b6a4f2692
md"""
## Dispatch on all arguments: rock–paper–scissors 🪨📜✂️

_Based on Mosè Giordano's blog post "[Rock–paper–scissors game in less than 10 lines of code](https://giordano.github.io/blog/2017-11-03-rock-paper-scissors)"._

We define an abstract type `Shape` and one (empty) concrete type per shape.
`Rock()` creates a value of type `Rock`. A rule of the game is a method of `play` for a pair of shapes:
the signature names the *types*, and we call it with *values*.
"""

# ╔═╡ bb71279c-e4be-11f1-bab3-450c508e370c
begin
	abstract type Shape end
	struct Rock     <: Shape end
	struct Paper    <: Shape end
	struct Scissors <: Shape end

	play(::Paper, ::Rock) = "Paper wins"
	play(::T, ::T) where {T <: Shape} = "Tie, try again"
end

# ╔═╡ bb7127b0-e4be-11f1-b9b2-1d2ccea16db6
play(Paper(), Rock()), play(Scissors(), Scissors())

# ╔═╡ bb7127e2-e4be-11f1-9f52-3f5de7d47107
md"""
Julia chose the method from the types of *both* arguments, without any `if` statements.
`play(Rock(), Paper())` has no matching method yet (try it!). You will complete the game, including
the symmetry `play(a, b) == play(b, a)`, in the exercise.

Unlike object-oriented languages, methods do not *belong* to a class. Anyone can add a method
to any function for any combination of types, including types and functions from other packages.
"""

# ╔═╡ 73da8190-f322-11f1-9c22-9ff18d99c7e9
md"""
### Ambiguous methods

Julia calls the **most specific** matching method. Sometimes no method is more specific than all the others:
"""

# ╔═╡ 73dad53c-f322-11f1-ad43-f7f4546643d9
begin
	combine(x::Int, y) = "the first argument is an Int"
	combine(x, y::Int) = "the second argument is an Int"
end

# ╔═╡ 73dad56e-f322-11f1-86be-b5149b9a03dd
try
	combine(1, 2)
catch err
	Text(sprint(showerror, err))
end

# ╔═╡ 73dad582-f322-11f1-9fb3-3d22e0e77ca8
md"""
Both methods match `combine(1, 2)` and neither is more specific, so Julia refuses to guess.
The error message suggests the fix: a method for exactly the overlap,

```julia
combine(x::Int, y::Int) = "both arguments are Ints"
```

Rock–paper–scissors has no such problem: the tie rule `play(::T, ::T)` is more specific than a
general rule `play(::Shape, ::Shape)`, so the tie rule wins whenever both shapes are the same.
Ambiguities mostly appear when several packages add methods to the same function;
`Test.detect_ambiguities` (or [Aqua.jl](https://github.com/JuliaTesting/Aqua.jl)) finds them.
"""

# ╔═╡ bb712800-e4be-11f1-9460-edd7c5f7a5ee
md"""
## Parametric types

Types can have **type parameters**. `Vec2{T}` is a whole family of types, one per element type `T`,
and Julia infers `T` from the constructor arguments.
"""

# ╔═╡ bb71281e-e4be-11f1-b80a-1b18fe604a7c
struct Vec2{T <: Number}
	x::T
	y::T
end

# ╔═╡ bb712832-e4be-11f1-a958-5741d4d89b84
Vec2(1, 2), Vec2(1.0, 2.0), Vec2(1//2, 3//4)

# ╔═╡ bb712846-e4be-11f1-aaff-ad07875ab2cd
md"""
To make `+` work for our type, we add a method to the existing function `Base.:+`.
Every generic function that uses `+` (like `sum`) now works for `Vec2` too.
"""

# ╔═╡ bb71286e-e4be-11f1-9e80-f18863b7b1c8
begin
	Base.:+(a::Vec2, b::Vec2) = Vec2(a.x + b.x, a.y + b.y)
	Base.:*(s::Number, a::Vec2) = Vec2(s * a.x, s * a.y)
end

# ╔═╡ bb7126ac-e4be-11f1-981e-0dca9e797fad
describe(42), describe(3.14), describe(1 + 2im), describe("hello"), describe([1, 2])

# ╔═╡ bb712882-e4be-11f1-b3b3-69eabee90422
sum([Vec2(1.0, 0.0), Vec2(0.0, 1.0), 2 * Vec2(2.0, 3.0)])

# ╔═╡ bb7128b4-e4be-11f1-a651-f7c0747c2d4c
md"""
## Composability

Generic code plus multiple dispatch means that packages work together even if their authors
never planned for it. [Measurements.jl](https://github.com/JuliaPhysics/Measurements.jl) adds numbers
with uncertainties, [Unitful.jl](https://github.com/PainterQubits/Unitful.jl) adds physical units.
Neither knows about the other, or about our code.
"""

# ╔═╡ bb7128dc-e4be-11f1-8f9f-d16fc87d0f59
kinetic_energy(m, v) = m * v^2 / 2

# ╔═╡ bb7128fa-e4be-11f1-9e2e-5df2052e1564
kinetic_energy(2.0, 3.0)

# ╔═╡ bb71290e-e4be-11f1-bf4e-41d45ae526c8
kinetic_energy(2.0 ± 0.1, 3.0 ± 0.2)

# ╔═╡ bb71292c-e4be-11f1-b282-ff253194f7fd
kinetic_energy((2.0 ± 0.1)u"kg", (3.0 ± 0.2)u"m/s") |> u"J"

# ╔═╡ bb712940-e4be-11f1-b4c4-251aa2e31c83
md"""
It also works for our own `Vec2`, which we wrote without thinking about uncertainties:
"""

# ╔═╡ bb712952-e4be-11f1-acd7-331f59692995
Vec2(1.0 ± 0.1, 2.0 ± 0.2) + Vec2(0.5 ± 0.1, 0.5 ± 0.1)

# ╔═╡ bb7179b8-e4be-11f1-b92a-496f176a5a2c
md"""
## Summary

- A **function** has many **methods**; the call picks one based on the types of all arguments.
- **Abstract types** group concrete types so one method can cover many of them.
- **Parametric types** like `Vec2{T}` are generic containers; the compiler generates
  specialized code for each concrete `T` (more on that in lecture 4).
- Extending existing functions (`Base.:+`, `show`, …) for your types makes them work with
  everything that is already written: this is the source of Julia's **composability**.

Further reading: the manual chapters on [Methods](https://docs.julialang.org/en/v1/manual/methods/)
and [Types](https://docs.julialang.org/en/v1/manual/types/).
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
PlutoTeachingTools = "661c6b06-c737-4d37-b85c-46df65de6f69"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
Unitful = "1986cc42-f94f-5a68-af5c-568840ba703d"

[compat]
Measurements = "~2.14.1"
PlutoTeachingTools = "~0.5.0"
PlutoUI = "~0.7.83"
Unitful = "~1.29.0"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.4"
manifest_format = "2.1"
project_hash = "aa7771d9aeed3292546e12f50323af9c093913f8"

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

[[deps.Calculus]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "9cb23bbb1127eefb022b022481466c0f1127d430"
registries = "General"
uuid = "49dc2e85-a5d0-5ad3-a950-438e2897f1b9"
version = "0.5.2"

[[deps.ColorTypes]]
deps = ["FixedPointNumbers", "Random"]
git-tree-sha1 = "af523e59de94de05b9b367a2ca4d63233aacd222"
registries = "General"
uuid = "3da002f7-5984-5a60-b8a6-cbb66c0b333f"
version = "0.12.5"
weakdeps = ["StyledStrings"]

    [deps.ColorTypes.extensions]
    StyledStringsExt = "StyledStrings"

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

[[deps.Measurements]]
deps = ["Calculus", "LinearAlgebra", "Printf"]
git-tree-sha1 = "cb47f69a1cab9dcec7ff4a5d6e163410d6905866"
registries = "General"
uuid = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
version = "2.14.1"

    [deps.Measurements.extensions]
    MeasurementsBaseTypeExt = "BaseType"
    MeasurementsJunoExt = "Juno"
    MeasurementsMakieExt = "Makie"
    MeasurementsRecipesBaseExt = "RecipesBase"
    MeasurementsSpecialFunctionsExt = "SpecialFunctions"
    MeasurementsUnitfulExt = "Unitful"

    [deps.Measurements.weakdeps]
    BaseType = "7fbed51b-1ef5-4d67-9085-a4a9b26f478c"
    Juno = "e5e0dc1b-0480-54bc-9374-aad01c23163d"
    Makie = "ee78f7c6-11fb-53f2-987a-cfe4a2b5a57a"
    RecipesBase = "3cdcf5f2-1ef4-517c-9805-6587b60abb01"
    SpecialFunctions = "276daf66-3868-5448-9aa4-cd146d93841b"
    Unitful = "1986cc42-f94f-5a68-af5c-568840ba703d"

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

[[deps.Unitful]]
deps = ["Dates", "LinearAlgebra", "Random"]
git-tree-sha1 = "1f0f9f401753701a7e4113b5056ca38d33875b55"
registries = "General"
uuid = "1986cc42-f94f-5a68-af5c-568840ba703d"
version = "1.29.0"

    [deps.Unitful.extensions]
    ConstructionBaseUnitfulExt = "ConstructionBase"
    ForwardDiffExt = "ForwardDiff"
    InverseFunctionsUnitfulExt = "InverseFunctions"
    LatexifyExt = ["Latexify", "LaTeXStrings"]
    NaNMathExt = "NaNMath"
    PrintfExt = "Printf"

    [deps.Unitful.weakdeps]
    ConstructionBase = "187b0558-2788-49d3-abe0-74a17ed4e7c9"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    InverseFunctions = "3587e190-3f89-42d0-90ee-14403ec27112"
    LaTeXStrings = "b964fa9f-0449-5b57-a5c2-d3ea65f4040f"
    Latexify = "23fbe1c1-3f47-55db-b15f-69d7ec21a316"
    NaNMath = "77ba4419-2d1f-58cd-9bb1-8ffee604a2e3"
    Printf = "de0858da-6303-5e67-8744-51eddeeeb8d7"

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
# ╟─bb7032c4-e4be-11f1-a3ae-c3a94a7b097f
# ╠═bb70c586-e4be-11f1-8c0a-ad8bb5e86826
# ╟─bb7125f0-e4be-11f1-82b1-b5717d439d52
# ╟─bb71261e-e4be-11f1-b83a-f7204abc92b2
# ╟─bb71265c-e4be-11f1-9b48-6316b16bfdee
# ╠═bb71268e-e4be-11f1-bbfe-2bd4c9420367
# ╠═bb7126ac-e4be-11f1-981e-0dca9e797fad
# ╠═bb7126c0-e4be-11f1-b4f4-736288ca541d
# ╟─bb7126d4-e4be-11f1-b932-7d2b93307c10
# ╠═bb7126e8-e4be-11f1-b900-61f4d1fc48b9
# ╟─bb71272e-e4be-11f1-a2d9-2f74a2058248
# ╠═bb712742-e4be-11f1-be05-45689ef079e3
# ╟─bb71276a-e4be-11f1-8e5c-4b7b6a4f2692
# ╠═bb71279c-e4be-11f1-bab3-450c508e370c
# ╠═bb7127b0-e4be-11f1-b9b2-1d2ccea16db6
# ╟─bb7127e2-e4be-11f1-9f52-3f5de7d47107
# ╟─73da8190-f322-11f1-9c22-9ff18d99c7e9
# ╠═73dad53c-f322-11f1-ad43-f7f4546643d9
# ╠═73dad56e-f322-11f1-86be-b5149b9a03dd
# ╟─73dad582-f322-11f1-9fb3-3d22e0e77ca8
# ╟─bb712800-e4be-11f1-9460-edd7c5f7a5ee
# ╠═bb71281e-e4be-11f1-b80a-1b18fe604a7c
# ╠═bb712832-e4be-11f1-a958-5741d4d89b84
# ╟─bb712846-e4be-11f1-aaff-ad07875ab2cd
# ╠═bb71286e-e4be-11f1-9e80-f18863b7b1c8
# ╠═bb712882-e4be-11f1-b3b3-69eabee90422
# ╟─bb7128b4-e4be-11f1-a651-f7c0747c2d4c
# ╠═bb7128c8-e4be-11f1-8f96-4d4b6def6433
# ╠═bb7128dc-e4be-11f1-8f9f-d16fc87d0f59
# ╠═bb7128fa-e4be-11f1-9e2e-5df2052e1564
# ╠═bb71290e-e4be-11f1-bf4e-41d45ae526c8
# ╠═bb71292c-e4be-11f1-b282-ff253194f7fd
# ╟─bb712940-e4be-11f1-b4c4-251aa2e31c83
# ╠═bb712952-e4be-11f1-acd7-331f59692995
# ╟─bb7179b8-e4be-11f1-b92a-496f176a5a2c
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
