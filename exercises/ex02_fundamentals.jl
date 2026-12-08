### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["exercise"]
#> title = "Exercise 2: Language fundamentals"
#> description = "Functions, arrays, broadcasting, and estimating π by throwing darts."
#> date = "2026-12-08"
#> order = "2"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# ╔═╡ 94706d14-e4bf-11f1-a1d1-4528d9a473ec
using PlutoUI, PlutoTeachingTools

# ╔═╡ 946fbd24-e4bf-11f1-8289-1f5e254bbfc4
md"""
# Exercise 2: Language fundamentals

Practice writing functions, working with arrays and broadcasting, and a small Monte Carlo simulation.

Each part has an empty cell where you write your answer, a cell that checks it, and a hidden solution.
Try it yourself first!
"""

# ╔═╡ 735a9124-f322-11f1-bddf-0f40fd6206bb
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

# ╔═╡ 9470ef76-e4bf-11f1-8059-e14cd3fb9718
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ 9470efbe-e4bf-11f1-ba1d-976bb86a1e5e
ChooseDisplayMode()

# ╔═╡ 9470f004-e4bf-11f1-8893-b3efbc185e38
md"""
## Part 1: Circle area

Write a function `circle_area(r)` that returns the area of a circle with radius `r`.

Use the built-in constant `π` (type `\pi` then press Tab). Do **not** hard-code an approximation like `3.14159`.
"""

# ╔═╡ 9470f02c-e4bf-11f1-a000-2ddd84acdac8
# Write circle_area here

# ╔═╡ 9470f086-e4bf-11f1-a5e7-df61486fd109
let
	if !@isdefined(circle_area)
		func_not_defined(:circle_area)
	else
		try
			if !(circle_area(1.0) ≈ π)
				keep_working(md"`circle_area(1.0)` should equal `π`.")
			elseif !(circle_area(2.0) ≈ 4π)
				keep_working(md"`circle_area(2.0)` should equal `4π`.")
			else
				correct()
			end
		catch e
			error_feedback(e, "`circle_area` threw an error:")
		end
	end
end

# ╔═╡ 9470f0b0-e4bf-11f1-a62a-671f4d5168ae
answer_box(hint(md"""
```julia
circle_area(r) = π * r^2
```
"""))

# ╔═╡ 9470f0fe-e4bf-11f1-a971-4b32d094615a
md"""
## Part 2: Quadratic formula

Write a function `quadratic(a, b, c)` that returns **both** roots of ``ax^2 + bx + c = 0`` as a tuple:

```math
x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}
```

Use `sqrt` or `√` (type `\sqrt` then Tab). Check: `quadratic(1, -3, 2)` should return the roots `2.0` and `1.0`, in either order.
"""

# ╔═╡ 9470f110-e4bf-11f1-89eb-6f619020e9e3
# Write quadratic here

# ╔═╡ 9470f1b4-e4bf-11f1-8e3c-7767d0840826
let
	if !@isdefined(quadratic)
		func_not_defined(:quadratic)
	else
		try
			roots = quadratic(1, -3, 2)
			if !(roots isa Tuple && length(roots) == 2)
				keep_working(md"`quadratic` should return a tuple of two roots, e.g. `(r1, r2)`.")
			elseif !(Set(roots) == Set([1.0, 2.0]))
				keep_working(md"`quadratic(1, -3, 2)` should return the roots `1.0` and `2.0`.")
			elseif !(Set(quadratic(2, 0, -8)) == Set([2.0, -2.0]))
				keep_working(md"`quadratic(2, 0, -8)` should return `2.0` and `-2.0`. Did you divide by `2a`?")
			else
				correct()
			end
		catch e
			error_feedback(e, "`quadratic` threw an error:")
		end
	end
end

# ╔═╡ 9470f252-e4bf-11f1-a1ad-fdb40e1131fc
answer_box(hint(md"""
```julia
function quadratic(a, b, c)
    disc = √(b^2 - 4a*c)
    return (-b + disc) / (2a), (-b - disc) / (2a)
end
```
"""))

# ╔═╡ 9470f278-e4bf-11f1-803f-f35e900fa79d
md"""
## Part 3: Broadcasting and comprehensions

Given the range `v = 1:10`:

1. store the squares of `v` in `sq_broadcast`, using **broadcasting**;
2. store the same vector in `sq_comp`, using an **array comprehension**;
3. store only the **even** squares in `even_sq`. Expected: `[4, 16, 36, 64, 100]`.
"""

# ╔═╡ 9470f298-e4bf-11f1-ab5f-3165d30cdc5c
v = 1:10

# ╔═╡ 9470f2ac-e4bf-11f1-8bca-6bdec32398a5
# Write sq_broadcast, sq_comp and even_sq here (one per cell, or in a begin … end block)

# ╔═╡ 9470f2fc-e4bf-11f1-b8e2-d3160576c5be
let
	if !@isdefined(sq_broadcast)
		var_not_defined(:sq_broadcast)
	elseif !@isdefined(sq_comp)
		var_not_defined(:sq_comp)
	elseif !@isdefined(even_sq)
		var_not_defined(:even_sq)
	elseif sq_broadcast != [x * x for x in 1:10]
		keep_working(md"`sq_broadcast` should be `[1, 4, 9, …, 100]`.")
	elseif sq_comp != sq_broadcast
		keep_working(md"`sq_comp` and `sq_broadcast` should be equal.")
	elseif even_sq != [4, 16, 36, 64, 100]
		keep_working(md"`even_sq` should be `[4, 16, 36, 64, 100]`.")
	else
		correct()
	end
end

# ╔═╡ 9470f32e-e4bf-11f1-a1ed-578e30e9a484
answer_box(hint(md"""
```julia
sq_broadcast = v .^ 2
sq_comp      = [x^2 for x in v]
even_sq      = [x^2 for x in v if iseven(x)]   # or: filter(iseven, v .^ 2)
```
"""))

# ╔═╡ 9470f360-e4bf-11f1-be78-a9dbc77dc3cb
md"""
## Part 4: Broadcasting your own function

Define a function `clamp01(x)` that clips a number to the interval ``[0, 1]``:
it returns `0.0` if `x < 0`, `1.0` if `x > 1`, and `x` otherwise.
Write it with `if`/`elseif`/`else`.

Then broadcast it over the vector `w` below and store the result in `clamped`.
"""

# ╔═╡ 9470f37c-e4bf-11f1-b859-518bc33e94e3
w = [-0.5, 0.0, 0.3, 0.7, 1.0, 1.5]

# ╔═╡ 9470f392-e4bf-11f1-9e07-e94174488d14
# Define clamp01 and compute clamped here

# ╔═╡ 9470f3ec-e4bf-11f1-a97b-d1ab18e178cc
let
	if !@isdefined(clamp01)
		func_not_defined(:clamp01)
	elseif !@isdefined(clamped)
		var_not_defined(:clamped)
	else
		try
			if !(clamp01(-1.0) == 0.0 && clamp01(0.5) == 0.5 && clamp01(2.0) == 1.0)
				keep_working(md"`clamp01` does not clip correctly. Check the boundary conditions.")
			elseif clamped != [0.0, 0.0, 0.3, 0.7, 1.0, 1.0]
				keep_working(md"`clamped` should be `[0.0, 0.0, 0.3, 0.7, 1.0, 1.0]`. Did you use `clamp01.(w)`?")
			else
				correct()
			end
		catch e
			error_feedback(e, "`clamp01` threw an error:")
		end
	end
end

# ╔═╡ 9470f432-e4bf-11f1-a1e6-574d49980ed5
answer_box(hint(md"""
```julia
function clamp01(x)
    if x < 0
        return 0.0
    elseif x > 1
        return 1.0
    else
        return x
    end
end

clamped = clamp01.(w)
```

Julia also has a built-in for this: `clamp.(w, 0.0, 1.0)`.
"""))

# ╔═╡ 9470f478-e4bf-11f1-819d-a3f6fbd832df
md"""
## Part 5: Estimating π with darts

You throw darts at a square board of side 2, centred at ``(0, 0)``, with a circle of radius 1 drawn on it.
Every dart lands at a uniformly random point of the square. The probability that a dart lands inside the circle is the ratio of the areas:

```math
\frac{N_\text{circle}}{N_\text{total}} \approx \frac{\pi r^2}{(2r)^2} = \frac{\pi}{4}
```

Write a function `estimate_pi(N)` that throws `N` darts and returns the resulting estimate of π.

- `rand()` returns a random number in ``[0, 1)``, so `2rand() - 1` is in ``[-1, 1)``.
- A dart at ``(x, y)`` is inside the circle if ``x^2 + y^2 < 1``.
"""

# ╔═╡ 9470f48c-e4bf-11f1-a87c-6163ed3c808f
# Write estimate_pi(N) here

# ╔═╡ 9470f4d2-e4bf-11f1-9be9-b5fc005de51f
let
	if !@isdefined(estimate_pi)
		func_not_defined(:estimate_pi)
	else
		try
			est = estimate_pi(1_000_000)
			if !(est isa Real)
				keep_working(md"`estimate_pi` should return a number.")
			elseif !(abs(est - π) < 0.02)
				keep_working(md"`estimate_pi(1_000_000)` returned $(est), which is too far from π. Did you multiply by 4?")
			else
				correct(md"Your estimate with a million darts: $(est)")
			end
		catch e
			error_feedback(e, "`estimate_pi` threw an error:")
		end
	end
end

# ╔═╡ 9470f516-e4bf-11f1-8d47-7b3fd1978ea5
answer_box(hint(md"""
```julia
function estimate_pi(N)
    inside = 0
    for _ in 1:N
        x = 2rand() - 1
        y = 2rand() - 1
        if x^2 + y^2 < 1
            inside += 1
        end
    end
    return 4 * inside / N
end
```
"""))

# ╔═╡ 9470f52c-e4bf-11f1-9a5b-d1f4a8120a75
md"""
How does the error shrink as you throw more darts? Try `N = 10^2, 10^4, 10^6` with broadcasting: `estimate_pi.(10 .^ (2:2:6))`.
"""

# ╔═╡ 9470f548-e4bf-11f1-9f87-393855970afb
md"""
## Part 6 (bonus): A 2D comprehension

Use a comprehension with two loop variables to build the **multiplication table** for 1 to 5:
a 5×5 matrix `T` with `T[i, j] == i * j`.
"""

# ╔═╡ 9470f55e-e4bf-11f1-be8f-81e68fd76190
# Write T here

# ╔═╡ 9470f590-e4bf-11f1-a07f-31310e9ecf0c
let
	if !@isdefined(T)
		var_not_defined(:T)
	elseif !(T isa AbstractMatrix && size(T) == (5, 5))
		keep_working(md"`T` should be a 5×5 matrix.")
	elseif T != [i * j for i in 1:5, j in 1:5]
		keep_working(md"`T[i, j]` should equal `i * j`.")
	else
		correct()
	end
end

# ╔═╡ 947161b0-e4bf-11f1-9292-d9a23e26ed1a
answer_box(hint(md"""
```julia
T = [i * j for i in 1:5, j in 1:5]

# Alternative: broadcasting a column against a row
T = (1:5) .* (1:5)'
```

The syntax `[expr for i in rows, j in cols]` produces a matrix directly.
"""))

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
# ╟─946fbd24-e4bf-11f1-8289-1f5e254bbfc4
# ╠═94706d14-e4bf-11f1-a1d1-4528d9a473ec
# ╟─735a9124-f322-11f1-bddf-0f40fd6206bb
# ╟─9470ef76-e4bf-11f1-8059-e14cd3fb9718
# ╟─9470efbe-e4bf-11f1-ba1d-976bb86a1e5e
# ╟─9470f004-e4bf-11f1-8893-b3efbc185e38
# ╠═9470f02c-e4bf-11f1-a000-2ddd84acdac8
# ╟─9470f086-e4bf-11f1-a5e7-df61486fd109
# ╟─9470f0b0-e4bf-11f1-a62a-671f4d5168ae
# ╟─9470f0fe-e4bf-11f1-a971-4b32d094615a
# ╠═9470f110-e4bf-11f1-89eb-6f619020e9e3
# ╟─9470f1b4-e4bf-11f1-8e3c-7767d0840826
# ╟─9470f252-e4bf-11f1-a1ad-fdb40e1131fc
# ╟─9470f278-e4bf-11f1-803f-f35e900fa79d
# ╠═9470f298-e4bf-11f1-ab5f-3165d30cdc5c
# ╠═9470f2ac-e4bf-11f1-8bca-6bdec32398a5
# ╟─9470f2fc-e4bf-11f1-b8e2-d3160576c5be
# ╟─9470f32e-e4bf-11f1-a1ed-578e30e9a484
# ╟─9470f360-e4bf-11f1-be78-a9dbc77dc3cb
# ╠═9470f37c-e4bf-11f1-b859-518bc33e94e3
# ╠═9470f392-e4bf-11f1-9e07-e94174488d14
# ╟─9470f3ec-e4bf-11f1-a97b-d1ab18e178cc
# ╟─9470f432-e4bf-11f1-a1e6-574d49980ed5
# ╟─9470f478-e4bf-11f1-819d-a3f6fbd832df
# ╠═9470f48c-e4bf-11f1-a87c-6163ed3c808f
# ╟─9470f4d2-e4bf-11f1-9be9-b5fc005de51f
# ╟─9470f516-e4bf-11f1-8d47-7b3fd1978ea5
# ╟─9470f52c-e4bf-11f1-9a5b-d1f4a8120a75
# ╟─9470f548-e4bf-11f1-9f87-393855970afb
# ╠═9470f55e-e4bf-11f1-be8f-81e68fd76190
# ╟─9470f590-e4bf-11f1-a07f-31310e9ecf0c
# ╟─947161b0-e4bf-11f1-9292-d9a23e26ed1a
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
