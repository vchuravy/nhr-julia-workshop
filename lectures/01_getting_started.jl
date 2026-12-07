### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["lecture"]
#> title = "1. Getting started"
#> description = "Why Julia? Installing Julia, the REPL, packages and environments, and working with Pluto notebooks."
#> date = "2026-12-08"
#> order = "1"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# This Pluto notebook uses @bind for interactivity. When running this notebook outside of Pluto, the following 'mock version' of @bind gives bound variables a default value (instead of an error).
macro bind(def, element)
    #! format: off
    return quote
        local iv = try Base.loaded_modules[Base.PkgId(Base.UUID("6e696c72-6542-2067-7265-42206c756150"), "AbstractPlutoDingetjes")].Bonds.initial_value catch; b -> missing; end
        local el = $(esc(element))
        global $(esc(def)) = Core.applicable(Base.get, el) ? Base.get(el) : iv(el)
        el
    end
    #! format: on
end

# ╔═╡ ac171eaa-e4be-11f1-8f64-c97ecc5f27ed
using PlutoUI, PlutoTeachingTools

# ╔═╡ ac167c34-e4be-11f1-a8c9-63d84e10742f
md"""
# 1. Getting started

Why Julia? Installing Julia, the REPL, packages and environments, and working with Pluto notebooks.
"""

# ╔═╡ ac178618-e4be-11f1-876d-37d54238794b
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ ac17864a-e4be-11f1-9edf-6b263b941142
ChooseDisplayMode()

# ╔═╡ ac178688-e4be-11f1-80e4-495c143e0ef2
md"""
## What's Julia? 🟢 🟣 🔴

Julia is a modern, dynamic, general-purpose, **compiled** programming language.

- It's interactive ("like Python"): use it in a REPL or in notebooks, like Jupyter (it's the "Ju") or Pluto (this one 🎈).
- The runtime includes a just-in-time (JIT) compiler and a garbage collector (GC) for automatic memory management.
- It is mainly used for technical computing, and fills a gap in the landscape of languages for numerical computing.
- Its main paradigm is **multiple dispatch**: what a function does depends on the types of _all_ its arguments (lecture 3).
"""

# ╔═╡ ac1786c4-e4be-11f1-a3ac-ef4b9e863b6f
md"""
## Why Julia? 😍

* Explorable and understandable
* Composability thanks to multiple dispatch
* User-defined types are as fast and compact as built-ins
* Code that is close to the mathematics
* No need to switch languages for performance...
* ...but you can still call C and Fortran libraries through a simple foreign function interface
* MIT licensed: free and open source
"""

# ╔═╡ ac17870a-e4be-11f1-a1ce-a58a840bcdbe
md"""
## The two-language problem

You prototype in one language (high-level, dynamic), but performance forces you to rewrite in another (low-level, static):

- for convenience, a scripting language (Python, R, MATLAB, ...)
- for the hard parts, a systems language (C, C++, Fortran)

This is pragmatic, but it has drawbacks:

- the hard parts are exactly where you would want the easier language;
- it builds a wall between *users* and *developers* of a code;
- the "sandwich problem": crossing the layers between user and system code is expensive;
- no optimisation across the language boundary.

In Julia, the high-level and the low-level code are **the same language**:
"""

# ╔═╡ ac178764-e4be-11f1-b989-8b30281876bc
TwoColumn(
md"""
**High-level**
```julia
A = rand(64, 64)
B = rand(64, 64)

C = A .+ B
```
""",
md"""
**Low-level**
```julia
function matadd!(C, A, B)
    size(C) == size(A) == size(B) ||
        throw(DimensionMismatch())
    m, n = size(A)
    @inbounds for j in 1:n
        @simd for i in 1:m
            C[i, j] = A[i, j] + B[i, j]
        end
    end
    return C
end
```
""")

# ╔═╡ ac178780-e4be-11f1-bac9-bdac86add623
md"""
## A first taste

The Mandelbrot iteration ``z_{n+1} = z_n^2 + c``: count how many steps it takes until ``|z| > 2``.
"""

# ╔═╡ ac1787b2-e4be-11f1-8871-5db6ab9d2f26
function mandel(z)
    c = z
    maxiter = 80
    for n in 1:maxiter
        if abs(z) > 2
            return n - 1
        end
        z = z^2 + c
    end
    return maxiter
end

# ╔═╡ ac1787c8-e4be-11f1-93d3-bf4fe42c4854
mandel(complex(0.3, -0.6))

# ╔═╡ ac1787e6-e4be-11f1-8b5f-033d6bc06923
md"""
Move the sliders and see the result update (this needs a running Pluto; on the static web page the sliders do nothing):

Real part: $(@bind x_re Slider(-2:0.01:1; default = 0.3, show_value = true))

Imaginary part: $(@bind x_im Slider(-1:0.01:1; default = -0.6, show_value = true))
"""

# ╔═╡ ac1787fa-e4be-11f1-81fc-f3209dd02680
mandel(complex(x_re, x_im))

# ╔═╡ ac178840-e4be-11f1-a448-c78e0f120eaf
md"""
## Installing Julia with juliaup

Use [juliaup](https://github.com/JuliaLang/juliaup), the official installer and version manager:

- Windows: `winget install --name Julia --id 9NJNWW8PVKMN -e -s msstore`
- macOS and Linux: `curl -fsSL https://install.julialang.org | sh`

```shell
juliaup status        # which versions are installed
juliaup update        # update to the newest release
juliaup add lts       # also install the long-term support version (1.10)
julia +lts            # start a specific version
```

!!! tip "Avoid"
    The `julia` from your Linux distribution's package manager: it is often old or built differently.

!!! info "On a cluster"
    Many HPC centres offer Julia as a module. juliaup also works in your home directory. More on this in lecture 5.
"""

# ╔═╡ ac178888-e4be-11f1-a8c7-c7b0cfe01cfa
md"""
## The REPL and its modes

Start `julia` in a terminal. The **R**ead-**E**val-**P**rint-**L**oop has several modes, selected by the first key you type:

| Key | Mode | Prompt | Use |
|:--|:--|:--|:--|
| | Julia | `julia>` | evaluate code |
| `?` | Help | `help?>` | documentation, e.g. `?sum` |
| `]` | Pkg | `(@v1.13) pkg>` | install and manage packages |
| `;` | Shell | `shell>` | run a shell command |

Press **Backspace** to go back to the Julia mode.

Some more tips:

- **Tab** completes names, and turns `\alpha` into `α`.
- `ans` holds the last result.
- The up arrow searches the history for lines that start with what you typed.
"""

# ╔═╡ ac1788cc-e4be-11f1-b4a8-a748db4fde2e
md"""
## Packages and environments

An **environment** is a folder with two files:

- `Project.toml`: the packages you depend on directly, and the versions you are compatible with.
- `Manifest.toml`: an automatically generated **record** of the exact versions of *all* packages (also the indirect ones).

```
julia> ]
(@v1.13) pkg> activate .              # use the environment in the current folder
(myproject) pkg> add BenchmarkTools   # add a package to it
(myproject) pkg> status               # what is installed
(myproject) pkg> update               # get newer versions within the compat bounds
(myproject) pkg> instantiate          # install exactly what the Manifest says
```

The same from code: `import Pkg; Pkg.activate("."); Pkg.add("BenchmarkTools")`.

!!! tip "Reproducibility"
    Commit `Project.toml` and `Manifest.toml` together with your code.
    With the same Julia version, `instantiate` gives your colleague (or you, in a year) exactly the same packages.
"""

# ╔═╡ ac178908-e4be-11f1-80a9-cbe0646f3c03
md"""
### What is in a `Project.toml`?

```toml
[deps]
BenchmarkTools = "6e4b80f9-dd63-53aa-95a3-0cdb28fa8baf"

[compat]
BenchmarkTools = "1.6"
julia = "1.10"
```

- `[deps]` maps package names to unique identifiers (UUIDs).
- `[compat]` uses [semantic versioning](https://semver.org/): `"1.6"` means any version in ``[1.6.0, 2.0.0)``.

Packages that need compiled libraries (HDF5, FFTW, MPI, ...) get **prebuilt binaries** through the package manager (built with [BinaryBuilder](https://binarybuilder.org/)). You do not need a compiler, `make` or a system library.
"""

# ╔═╡ ac17891a-e4be-11f1-8be2-1d13d9a64d24
Base.active_project()

# ╔═╡ ac178958-e4be-11f1-814f-8960e3c0895f
md"""
## Working with Pluto notebooks

Pluto is a **reactive** notebook: when you change a cell, all cells that depend on it run again. There is no hidden state, and the order of cells on the page does not matter.

```
julia> ]
(@v1.13) pkg> add Pluto
julia> using Pluto
julia> Pluto.run()
```

In this workshop, open a notebook with **"Edit or run this notebook"** at the top right of the web page, or paste its URL into Pluto's "Open a notebook" box.

Some rules:

- A variable can only be defined in one cell.
- One expression per cell. Use `begin ... end` (or `let ... end`) to group several lines.
- `Shift + Enter` runs a cell, `Ctrl + Enter` runs it and adds a new cell below.
"""

# ╔═╡ ac17896c-e4be-11f1-9d5c-3126dc574874
a = 3

# ╔═╡ ac178980-e4be-11f1-9677-3fe593c700f0
b = a^2 + 1

# ╔═╡ ac17d0c0-e4be-11f1-bb58-479502367f09
md"""
Change `a` above and `b` updates. Pluto also has a **built-in package manager**: `using SomePackage` in a cell installs it, and the exact versions are saved *inside the notebook file*. Open a notebook file in a text editor and look at the end!

!!! info "Resources"
    - [Modern Julia Workflows](https://modernjuliaworkflows.org/): a guide to the tools
    - [Julia documentation](https://docs.julialang.org)
    - [Julia Discourse](https://discourse.julialang.org): ask questions
    - [Pluto.jl](https://plutojl.org)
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
# ╟─ac167c34-e4be-11f1-a8c9-63d84e10742f
# ╠═ac171eaa-e4be-11f1-8f64-c97ecc5f27ed
# ╟─ac178618-e4be-11f1-876d-37d54238794b
# ╟─ac17864a-e4be-11f1-9edf-6b263b941142
# ╟─ac178688-e4be-11f1-80e4-495c143e0ef2
# ╟─ac1786c4-e4be-11f1-a3ac-ef4b9e863b6f
# ╟─ac17870a-e4be-11f1-a1ce-a58a840bcdbe
# ╟─ac178764-e4be-11f1-b989-8b30281876bc
# ╟─ac178780-e4be-11f1-bac9-bdac86add623
# ╠═ac1787b2-e4be-11f1-8871-5db6ab9d2f26
# ╠═ac1787c8-e4be-11f1-93d3-bf4fe42c4854
# ╟─ac1787e6-e4be-11f1-8b5f-033d6bc06923
# ╠═ac1787fa-e4be-11f1-81fc-f3209dd02680
# ╟─ac178840-e4be-11f1-a448-c78e0f120eaf
# ╟─ac178888-e4be-11f1-a8c7-c7b0cfe01cfa
# ╟─ac1788cc-e4be-11f1-b4a8-a748db4fde2e
# ╟─ac178908-e4be-11f1-80a9-cbe0646f3c03
# ╠═ac17891a-e4be-11f1-8be2-1d13d9a64d24
# ╟─ac178958-e4be-11f1-814f-8960e3c0895f
# ╠═ac17896c-e4be-11f1-9d5c-3126dc574874
# ╠═ac178980-e4be-11f1-9677-3fe593c700f0
# ╟─ac17d0c0-e4be-11f1-bb58-479502367f09
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
