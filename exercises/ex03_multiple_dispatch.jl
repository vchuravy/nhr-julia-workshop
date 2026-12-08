### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["exercise"]
#> title = "Exercise 3: Multiple dispatch"
#> description = "Write your own methods, a parametric point type, and play rock–paper–scissors with dispatch."
#> date = "2026-12-08"
#> order = "3"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# ╔═╡ 06e30150-e4bf-11f1-8a44-bfd57b645253
using PlutoUI, PlutoTeachingTools

# ╔═╡ 06e3d4c2-e4bf-11f1-a08f-49fe3e312512
using LinearAlgebra

# ╔═╡ 06e1d8b6-e4bf-11f1-940a-818092992fdf
md"""
# Exercise 3: Multiple dispatch

Write your own methods, a parametric point type, and play rock–paper–scissors with dispatch.

Work through the parts in order. The box below each part tells you whether your solution is correct.
If you are stuck, open the hint.
"""

# ╔═╡ 7378df4e-f322-11f1-9083-3d496c1c038f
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

# ╔═╡ 06e3d410-e4bf-11f1-beb6-cd6cb50e4d01
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ 06e3d47c-e4bf-11f1-b040-1340406d9068
ChooseDisplayMode()

# ╔═╡ 06e3d558-e4bf-11f1-ab55-e7385acc7957
md"""
## Part 1 — Dispatch on abstract types

Define a function `my_abs` with two methods:

- `my_abs(x::Real)` returns the absolute value of a real number (without calling `abs`).
- `my_abs(z::Complex)` returns the modulus ``\sqrt{\mathrm{re}(z)^2 + \mathrm{im}(z)^2}``.
  Use `real(z)` and `imag(z)`.

Check: `my_abs(-3) == 3`, `my_abs(3.0) == 3.0` and `my_abs(3 + 4im) == 5.0`.
Then use `methods(my_abs)` and `@which my_abs(3 + 4im)` to see what you built.
"""

# ╔═╡ 06e3d58a-e4bf-11f1-91d0-8956f986cdb4
# Write my_abs here

# ╔═╡ 06e3d634-e4bf-11f1-b8f3-77836a91918a
let
	if !@isdefined(my_abs)
		func_not_defined(:my_abs)
	else
		try
			if !(my_abs(-3) == 3)
				keep_working(md"`my_abs(-3)` should equal `3`.")
			elseif !(my_abs(3.0) == 3.0)
				keep_working(md"`my_abs(3.0)` should equal `3.0`.")
			elseif !(my_abs(3 + 4im) ≈ 5.0)
				keep_working(md"`my_abs(3 + 4im)` should equal `5.0`.")
			elseif which(my_abs, Tuple{Int}) === which(my_abs, Tuple{Complex{Int}})
				almost(md"""
				The results are right, but **one method** handles both real and complex numbers.
				Write two methods, `my_abs(x::Real)` and `my_abs(z::Complex)`, and let dispatch
				choose between them instead of checking the type with `isa` or `if`.
				""")
			else
				correct()
			end
		catch e
			error_feedback(e, "Your function threw an error:")
		end
	end
end

# ╔═╡ 06e3d68e-e4bf-11f1-afdf-1bee2dc901ab
answer_box(hint(md"""
```julia
my_abs(x::Real)    = x >= 0 ? x : -x
my_abs(z::Complex) = sqrt(real(z)^2 + imag(z)^2)
```
`@which my_abs(3 + 4im)` shows that the `Complex` method is used.
"""))

# ╔═╡ 06e3d71a-e4bf-11f1-96ae-8b9e853ca8fe
md"""
## Part 2 — Rock–paper–scissors

In the lecture we started the game. The shapes are defined for you below.
`Rock()` creates a *value* of type `Rock`. Define the function `play` so that, called with two shapes
like `play(Paper(), Rock())`, it returns:

| Combination | Result |
|---|---|
| Rock vs Scissors | `"Rock wins"` |
| Paper vs Rock | `"Paper wins"` |
| Scissors vs Paper | `"Scissors wins"` |
| Same vs Same | `"Tie, try again"` |
| Reversed order | the same result, e.g. `play(Rock(), Paper()) == "Paper wins"` |

!!! note "Question"
    There are 9 combinations. Can you use dispatch so that you need only **5** methods?
"""

# ╔═╡ 06e3d760-e4bf-11f1-bf05-99a2514b64a2
begin
	abstract type Shape end
	struct Rock     <: Shape end
	struct Paper    <: Shape end
	struct Scissors <: Shape end
end

# ╔═╡ 06e3d792-e4bf-11f1-8b55-7f19457efa12
# Write the methods of play here

# ╔═╡ 06e3d896-e4bf-11f1-a1a8-ab277d160193
let
	if !@isdefined(play)
		func_not_defined(:play)
	else
		try
			if !(play(Paper(), Scissors()) == "Scissors wins")
				keep_working(md"`play(Paper(), Scissors())` should return `\"Scissors wins\"`.")
			elseif !(play(Scissors(), Paper()) == "Scissors wins")
				keep_working(md"`play(Scissors(), Paper())` should return `\"Scissors wins\"`.")
			elseif !(play(Rock(), Paper()) == "Paper wins")
				keep_working(md"`play(Rock(), Paper())` should return `\"Paper wins\"`.")
			elseif !(play(Paper(), Rock()) == "Paper wins")
				keep_working(md"`play(Paper(), Rock())` should return `\"Paper wins\"`.")
			elseif !(play(Rock(), Scissors()) == "Rock wins")
				keep_working(md"`play(Rock(), Scissors())` should return `\"Rock wins\"`.")
			elseif !(play(Scissors(), Rock()) == "Rock wins")
				keep_working(md"`play(Scissors(), Rock())` should return `\"Rock wins\"`.")
			elseif !all(play(S, S) == "Tie, try again" for S in (Rock(), Paper(), Scissors()))
				keep_working(md"Two equal shapes should return `\"Tie, try again\"`.")
			elseif length(methods(play)) > 5
				almost(md"All outcomes are correct! But you defined **$(length(methods(play))) methods**. Can you get it down to 5? Think about symmetry and one method for all ties.")
			else
				correct()
			end
		catch e
			if e isa MethodError
				error_feedback(e, "`play` has no method for some combination:")
			else
				error_feedback(e, "Your function threw an error:")
			end
		end
	end
end

# ╔═╡ 06e3d904-e4bf-11f1-8840-4150bb40450e
answer_box(hint(md"""
```julia
play(::Paper, ::Rock)     = "Paper wins"
play(::Paper, ::Scissors) = "Scissors wins"
play(::Rock,  ::Scissors) = "Rock wins"
play(::T, ::T) where {T <: Shape} = "Tie, try again"
play(a::Shape, b::Shape) = play(b, a)  # symmetry
```
Three winning rules, one rule for all ties, and one rule that swaps the arguments.
The more specific methods win over the generic swap rule.
"""))

# ╔═╡ 06e3d954-e4bf-11f1-8f74-1f59cf1d4ab4
if @isdefined(play)
	try
		play(Scissors(), rand([Scissors(), Paper(), Rock()]))
	catch e
		md"`play` is not complete yet."
	end
end

# ╔═╡ 06e3da08-e4bf-11f1-b60d-39d77b69f511
md"""
## Part 3 — A parametric point type

Define a parametric struct that works for any real element type:

```julia
struct Point{T <: Real}
    x::T
    y::T
end
```

Then add methods so that points can be added and scaled, and have a length:

- `Base.:+(a::Point, b::Point)` returns the component-wise sum,
- `Base.:*(s::Real, p::Point)` scales both components by `s`,
- `LinearAlgebra.norm(p::Point)` returns ``\sqrt{x^2 + y^2}``.

Check that `Point(3, 4)` (integers) and `Point(3.0f0, 4.0f0)` (`Float32`) both work,
and that `norm` of a `Float32` point returns a `Float32`.

!!! tip
    Put the struct and its methods together in one `begin … end` cell.
"""

# ╔═╡ 06e3da30-e4bf-11f1-938e-17a26a55fcba
# Define Point{T} and its methods here

# ╔═╡ 06e3daee-e4bf-11f1-9dd8-9ddd50f6da50
let
	if !@isdefined(Point)
		func_not_defined(:Point)
	else
		try
			p = Point(3, 4)
			q = Point(3.0f0, 4.0f0)
			if !(p + Point(1, 1) isa Point && (p + Point(1, 1)).x == 4 && (p + Point(1, 1)).y == 5)
				keep_working(md"`Point(3, 4) + Point(1, 1)` should be `Point(4, 5)`.")
			elseif !(2 * p isa Point && (2 * p).x == 6 && (2 * p).y == 8)
				keep_working(md"`2 * Point(3, 4)` should be `Point(6, 8)`.")
			elseif !(norm(p) ≈ 5.0)
				keep_working(md"`norm(Point(3, 4))` should be `5.0`.")
			elseif !(norm(q) isa Float32)
				keep_working(md"`norm(Point(3.0f0, 4.0f0))` should return a `Float32`, got a $(as_code(typeof(norm(q)))).")
			else
				correct()
			end
		catch e
			error_feedback(e, "Your code threw an error:")
		end
	end
end

# ╔═╡ 06e3db70-e4bf-11f1-8e85-05611059f4dd
answer_box(hint(md"""
```julia
begin
    struct Point{T <: Real}
        x::T
        y::T
    end

    Base.:+(a::Point, b::Point)  = Point(a.x + b.x, a.y + b.y)
    Base.:*(s::Real,  p::Point)  = Point(s * p.x, s * p.y)
    LinearAlgebra.norm(p::Point) = sqrt(p.x^2 + p.y^2)
end
```
`sqrt` keeps the precision: `sqrt(3.0f0^2 + 4.0f0^2)` is a `Float32`.
"""))

# ╔═╡ 06e3db98-e4bf-11f1-bec2-65abe9ad9a60
md"""
Because `+` now works for `Point`, so does every generic function built on it:
"""

# ╔═╡ 06e3dbea-e4bf-11f1-b97b-ad52c8d30923
if @isdefined(Point)
	try
		sum([Point(1, 2), Point(3, 4), Point(5, 6)])
	catch e
		md"Define `Base.:+` for `Point` first."
	end
end

# ╔═╡ 06e3dc42-e4bf-11f1-a3bb-4d308ecd741a
md"""
## Bonus — Custom display

By default a point is shown as `Point{Float64}(3.0, 4.0)`. Add a method to `Base.show`
so that it is shown as `(3.0, 4.0)` instead:

```julia
Base.show(io::IO, p::Point) = ...
```

Use `print(io, ...)` to write to `io`.
"""

# ╔═╡ 06e3dc6a-e4bf-11f1-b1b8-3559f327d2a7
# Write your show method here

# ╔═╡ 06e3dcf6-e4bf-11f1-92de-2bec030679a3
let
	if !@isdefined(Point)
		func_not_defined(:Point)
	else
		try
			s = sprint(show, Point(3.0, 4.0))
			if s == "(3.0, 4.0)"
				correct()
			else
				keep_working(md"`Point(3.0, 4.0)` should be shown as `(3.0, 4.0)`, but it is shown as $(as_code(s)).")
			end
		catch e
			error_feedback(e, "Your code threw an error:")
		end
	end
end

# ╔═╡ 06e48ac0-e4bf-11f1-b80a-bdf1900de652
answer_box(hint(md"""
```julia
Base.show(io::IO, p::Point) = print(io, "(", p.x, ", ", p.y, ")")
```
Now `Point(3.0, 4.0)` is shown as `(3.0, 4.0)` everywhere: in Pluto, in the REPL, and inside arrays.
"""))

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
PlutoTeachingTools = "661c6b06-c737-4d37-b85c-46df65de6f69"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"

[compat]
PlutoTeachingTools = "~0.5.0"
PlutoUI = "~0.7.83"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.4"
manifest_format = "2.1"
project_hash = "ebd79791a570d8b0b4c9674b3d93744189256252"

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
# ╟─06e1d8b6-e4bf-11f1-940a-818092992fdf
# ╠═06e30150-e4bf-11f1-8a44-bfd57b645253
# ╟─7378df4e-f322-11f1-9083-3d496c1c038f
# ╟─06e3d410-e4bf-11f1-beb6-cd6cb50e4d01
# ╟─06e3d47c-e4bf-11f1-b040-1340406d9068
# ╠═06e3d4c2-e4bf-11f1-a08f-49fe3e312512
# ╟─06e3d558-e4bf-11f1-ab55-e7385acc7957
# ╠═06e3d58a-e4bf-11f1-91d0-8956f986cdb4
# ╟─06e3d634-e4bf-11f1-b8f3-77836a91918a
# ╟─06e3d68e-e4bf-11f1-afdf-1bee2dc901ab
# ╟─06e3d71a-e4bf-11f1-96ae-8b9e853ca8fe
# ╠═06e3d760-e4bf-11f1-bf05-99a2514b64a2
# ╠═06e3d792-e4bf-11f1-8b55-7f19457efa12
# ╟─06e3d896-e4bf-11f1-a1a8-ab277d160193
# ╟─06e3d904-e4bf-11f1-8840-4150bb40450e
# ╠═06e3d954-e4bf-11f1-8f74-1f59cf1d4ab4
# ╟─06e3da08-e4bf-11f1-b60d-39d77b69f511
# ╠═06e3da30-e4bf-11f1-938e-17a26a55fcba
# ╟─06e3daee-e4bf-11f1-9dd8-9ddd50f6da50
# ╟─06e3db70-e4bf-11f1-8e85-05611059f4dd
# ╟─06e3db98-e4bf-11f1-bec2-65abe9ad9a60
# ╠═06e3dbea-e4bf-11f1-b97b-ad52c8d30923
# ╟─06e3dc42-e4bf-11f1-a3bb-4d308ecd741a
# ╠═06e3dc6a-e4bf-11f1-b1b8-3559f327d2a7
# ╟─06e3dcf6-e4bf-11f1-92de-2bec030679a3
# ╟─06e48ac0-e4bf-11f1-b80a-bdf1900de652
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
