### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["lecture"]
#> title = "2. Language fundamentals"
#> description = "Variables, types, functions, control flow, arrays and broadcasting."
#> date = "2026-12-08"
#> order = "2"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# ╔═╡ 92bc6e64-e4bf-11f1-9e72-9db33319caa6
using PlutoUI, PlutoTeachingTools

# ╔═╡ 92bbb208-e4bf-11f1-9731-67777caf5003
md"""
# 2. Language fundamentals

Types, functions, control flow, arrays and structs: the parts of Julia you need to read and write everyday code.
"""

# ╔═╡ 92bd20fa-e4bf-11f1-8780-6be978098c54
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ 92bd2142-e4bf-11f1-b8e6-71d33be2440f
ChooseDisplayMode()

# ╔═╡ 92bd2188-e4bf-11f1-8d29-111ff7c4a72d
md"""
## Values and types

Julia is **dynamically typed**: variables do not need type declarations.
But every *value* has a concrete type, and you can ask for it with `typeof`.

Integer division is `÷` (type `\div` then Tab), `/` always gives a floating-point number.
"""

# ╔═╡ 92bd21b0-e4bf-11f1-90bc-47458c99fd84
1 + 2, 3 * 4, 10 / 3, 10 ÷ 3, 2^10, sqrt(2)

# ╔═╡ 92bd21d0-e4bf-11f1-b5b4-71d5ece4fb97
typeof(1), typeof(1.0), typeof("hello"), typeof(true), typeof(1 + 2im)

# ╔═╡ 92bd21fe-e4bf-11f1-ab34-59ca89863f79
md"""
### Strings and Unicode

- Strings use double quotes; values are interpolated into them with a dollar sign and parentheses (see below).
- Concatenation is `*`, repetition is `^`.
- Identifiers can use Unicode, so code can look like the maths on paper.
  In the REPL, Pluto and VS Code type `\alpha` and press Tab to get `α`.
"""

# ╔═╡ 92bd221e-e4bf-11f1-a3f8-f5001ca431fb
let
	name = "Julia"
	α = 0.01
	"Hello, $(name)! α = $(α), 1 + 1 = $(1 + 1)" * "!"^3
end

# ╔═╡ 92bd2246-e4bf-11f1-a33e-a7ab9a33afeb
md"""
## Functions

There are three common ways to write a function:
"""

# ╔═╡ 92bd226e-e4bf-11f1-aa60-ff62accdb87a
begin
	# Long form
	function greet(name)
		return "Hello, $(name)!"
	end

	# Short form, for one-liners
	square(x) = x^2
end

# ╔═╡ 92bd228c-e4bf-11f1-a839-a955c7cd1397
greet("NHR"), square(5), square(1.5)

# ╔═╡ 92bd22aa-e4bf-11f1-8f20-d3a1511a9fef
# Anonymous functions are handy as arguments to other functions
map(x -> x^3, 1:5)

# ╔═╡ 92bd22d4-e4bf-11f1-a07f-d5860e5a9d6f
md"""
### Positional and keyword arguments

Arguments after the `;` are **keyword arguments**: they are passed by name and can come in any order.
Both kinds can have default values.
"""

# ╔═╡ 92bd22fa-e4bf-11f1-b130-1faf69e86ec8
begin
	function power(x, n = 2; verbose = false)
		verbose && println("computing $(x)^$(n)")
		return x^n
	end
	power(3), power(2, 10), power(2, 10; verbose = true)
end

# ╔═╡ 92bd2340-e4bf-11f1-8513-855b7c29fd2c
md"""
## Control flow

`if`/`elseif`/`else`, `for` and `while` work as you would expect. Blocks end with `end`; indentation does not matter.

As an example, the **Newton method** finds a zero of a function ``f`` by repeatedly following the tangent line:

```math
x_{k+1} = x_k - \frac{f(x_k)}{f'(x_k)}
```
"""

# ╔═╡ 92bd2372-e4bf-11f1-9079-67a125901cbe
function newton(f, df, x; tol = 1e-12, maxiter = 50)
	for i in 1:maxiter
		step = f(x) / df(x)
		x -= step
		if abs(step) < tol
			return x
		end
	end
	error("Newton did not converge after $(maxiter) iterations")
end

# ╔═╡ 92bd2390-e4bf-11f1-b58f-17b776cbbc0f
# Solve x² - 2 = 0, i.e. compute √2. Functions are passed like any other value.
newton(x -> x^2 - 2, x -> 2x, 1.0), sqrt(2)

# ╔═╡ 92bd23b8-e4bf-11f1-aa4f-05cdf774b04c
md"""
## Arrays

- Indices start at **1**, the last element is `end`.
- Matrices are written row by row; `;` separates rows. They are stored **column-major** (like Fortran and MATLAB).
"""

# ╔═╡ 92bd23e0-e4bf-11f1-a475-373731c36de9
begin
	v = [1, 2, 3, 4, 5]
	M = [1 2 3;
	     4 5 6]
	v[1], v[end], v[2:3], M[2, 3], size(M)
end

# ╔═╡ 92bd2408-e4bf-11f1-8db2-a33fd0b2d686
md"""
### Broadcasting: the dot

Put a `.` after a function name (or before an operator) to apply it **element-wise**.
This works for *every* function, including your own, and fused dot expressions run as one loop without temporary arrays.
"""

# ╔═╡ 92bd2426-e4bf-11f1-9852-b5e83be6afd7
v .^ 2, square.(v), sin.(v) .+ 1

# ╔═╡ 92bd2444-e4bf-11f1-9fc9-7b781fb5ff04
md"""
### Comprehensions and higher-order functions

A comprehension builds an array from a loop expression.
Functions such as `map`, `filter` and `sum` take other functions as arguments.
"""

# ╔═╡ 92bd2458-e4bf-11f1-bcad-8f2e34618d30
[x^2 for x in 1:10 if isodd(x)]

# ╔═╡ 92bd2476-e4bf-11f1-b5d9-ed19ba9ffd2e
filter(iseven, v), sum(x -> x^2, 1:100)

# ╔═╡ 92bd2494-e4bf-11f1-950b-552e305d9e8b
md"""
## Structs

A `struct` groups named fields into a new type. Structs are **immutable**: once created, their fields cannot change.
That lets the compiler store them efficiently, much like a number.
"""

# ╔═╡ 92bd24bc-e4bf-11f1-a38f-c1fff0722478
begin
	struct Particle
		position::Float64
		velocity::Float64
	end
	p = Particle(0.0, 2.5)
	p.position, p.velocity
end

# ╔═╡ 92bd24e4-e4bf-11f1-acce-c3d212dee172
# Changing a field of an immutable struct is an error
try
	p.position = 1.0
catch e
	e
end

# ╔═╡ 92bd24f8-e4bf-11f1-ac2f-b5ab4bd8d3c0
md"""
If you really need to change fields in place, use a `mutable struct`. **Rule of thumb:** start with `struct`.
"""

# ╔═╡ 92bd252a-e4bf-11f1-8bad-87939ff603b2
begin
	mutable struct Counter
		count::Int
	end
	c = Counter(0)
	for _ in 1:3
		c.count += 1
	end
	c
end

# ╔═╡ 92bd9c6a-e4bf-11f1-86c3-c7530cf64d2e
md"""
## Summary

| | |
|---|---|
| Types | every value has one, `typeof(x)` |
| Functions | `function f(x) … end`, `f(x) = …`, `x -> …`, keyword args after `;` |
| Control flow | `if`/`elseif`/`else`, `for`, `while`, all closed with `end` |
| Arrays | 1-based, column-major, `.` broadcasts any function, `[f(x) for x in xs]` |
| Structs | `struct` (immutable, default) and `mutable struct` |

!!! tip "Getting help"
    In the REPL, type `?` followed by a name, e.g. `?sum`. In Pluto, open the *Live Docs* panel at the bottom right.

Next: Functions in Julia are really collections of **methods**, chosen by **multiple dispatch**.
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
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
project_hash = "fa0b80b9ef5d4fb168114e8c54f0e4effdb3184e"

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
# ╟─92bbb208-e4bf-11f1-9731-67777caf5003
# ╠═92bc6e64-e4bf-11f1-9e72-9db33319caa6
# ╟─92bd20fa-e4bf-11f1-8780-6be978098c54
# ╟─92bd2142-e4bf-11f1-b8e6-71d33be2440f
# ╟─92bd2188-e4bf-11f1-8d29-111ff7c4a72d
# ╠═92bd21b0-e4bf-11f1-90bc-47458c99fd84
# ╠═92bd21d0-e4bf-11f1-b5b4-71d5ece4fb97
# ╟─92bd21fe-e4bf-11f1-ab34-59ca89863f79
# ╠═92bd221e-e4bf-11f1-a3f8-f5001ca431fb
# ╟─92bd2246-e4bf-11f1-a33e-a7ab9a33afeb
# ╠═92bd226e-e4bf-11f1-aa60-ff62accdb87a
# ╠═92bd228c-e4bf-11f1-a839-a955c7cd1397
# ╠═92bd22aa-e4bf-11f1-8f20-d3a1511a9fef
# ╟─92bd22d4-e4bf-11f1-a07f-d5860e5a9d6f
# ╠═92bd22fa-e4bf-11f1-b130-1faf69e86ec8
# ╟─92bd2340-e4bf-11f1-8513-855b7c29fd2c
# ╠═92bd2372-e4bf-11f1-9079-67a125901cbe
# ╠═92bd2390-e4bf-11f1-b58f-17b776cbbc0f
# ╟─92bd23b8-e4bf-11f1-aa4f-05cdf774b04c
# ╠═92bd23e0-e4bf-11f1-a475-373731c36de9
# ╟─92bd2408-e4bf-11f1-8db2-a33fd0b2d686
# ╠═92bd2426-e4bf-11f1-9852-b5e83be6afd7
# ╟─92bd2444-e4bf-11f1-9fc9-7b781fb5ff04
# ╠═92bd2458-e4bf-11f1-bcad-8f2e34618d30
# ╠═92bd2476-e4bf-11f1-b5d9-ed19ba9ffd2e
# ╟─92bd2494-e4bf-11f1-950b-552e305d9e8b
# ╠═92bd24bc-e4bf-11f1-a38f-c1fff0722478
# ╠═92bd24e4-e4bf-11f1-acce-c3d212dee172
# ╟─92bd24f8-e4bf-11f1-ac2f-b5ab4bd8d3c0
# ╠═92bd252a-e4bf-11f1-8bad-87939ff603b2
# ╟─92bd9c6a-e4bf-11f1-86c3-c7530cf64d2e
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
