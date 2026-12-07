### A Pluto.jl notebook ###
# v1.1.0

#> [frontmatter]
#> tags = ["lecture"]
#> title = "5. Towards HPC"
#> description = "A first look at multithreading, GPU programming, and distributed computing in Julia."
#> date = "2026-12-08"
#> order = "5"
#> 
#>     [[frontmatter.author]]
#>     name = "Valentin Churavy"
#>     url = "https://vchuravy.dev"
#>     image = "https://github.com/vchuravy.png?size=48"

using Markdown
using InteractiveUtils

# ╔═╡ d08d2c0c-e4be-11f1-a1d6-91f760cf520a
using PlutoUI, PlutoTeachingTools

# ╔═╡ d08dd206-e4be-11f1-ad65-97260fb9212f
using OhMyThreads, ChunkSplitters, KernelAbstractions, BenchmarkTools, LinearAlgebra

# ╔═╡ d08c56c4-e4be-11f1-b8e5-f986c54f8060
md"""
# 5. Towards HPC

A first look at multithreading, GPUs with KernelAbstractions, and distributed computing with MPI, and how to run Julia on an HPC cluster.
"""

# ╔═╡ d08dd17a-e4be-11f1-9c1b-59ec9f0e903b
PlutoUI.TableOfContents(; depth = 3)

# ╔═╡ d08dd1d4-e4be-11f1-aff1-55dd79c0676c
ChooseDisplayMode()

# ╔═╡ d08dd256-e4be-11f1-beaa-776fef6ad046
md"""
## Why parallelism?

- Since around 2005, single cores no longer get much faster (the end of *Dennard scaling*).
  Instead, chips get **more cores**, wider vector units, and accelerators (GPUs).
- Your laptop already has several cores. A node of an HPC cluster has 64–256, plus maybe 4 GPUs.
- To use that hardware, your program has to do several things **at the same time**.

| Level | Hardware | Julia tools |
|:------|:---------|:------------|
| Shared memory | the cores of one machine | tasks, `Threads.@spawn`, `Threads.@threads`, OhMyThreads.jl |
| Accelerators | GPUs | CUDA.jl, AMDGPU.jl, Metal.jl, oneAPI.jl, KernelAbstractions.jl |
| Distributed memory | many nodes, connected by a network | MPI.jl, Distributed.jl |
"""

# ╔═╡ d08dd274-e4be-11f1-91b4-ddfe63982c23
Sys.CPU_THREADS  # logical CPU threads on this machine

# ╔═╡ d08dd2c6-e4be-11f1-ae5f-09eca727c095
md"""
### Amdahl's law

A program has a serial fraction ``s`` and a parallel fraction ``p = 1 - s``.
With ``N`` workers the best possible **speedup** ``t_1 / t_N`` is

```math
\text{Speedup}(N) = \frac{1}{s + p/N} \quad\xrightarrow{N\to\infty}\quad \frac{1}{s}
```

- **Strong scaling:** fixed problem size, more workers. Limited by Amdahl's law.
- **Weak scaling:** the problem grows with the number of workers. The goal is constant run time.
"""

# ╔═╡ d08dd2f8-e4be-11f1-922b-ef6daf22fed5
let
	amdahl(s, N) = 1 / (s + (1 - s) / N)
	fractions = (0.0, 0.01, 0.05, 0.1, 0.25)
	header = "| ``N`` | " * join(("s = $(round(Int, 100s)) %" for s in fractions), " | ") * " |"
	sep = "|---:|" * repeat("---:|", length(fractions))
	rows = ["| $N | " * join((string(round(amdahl(s, N); digits = 1)) for s in fractions), " | ") * " |"
	        for N in (1, 2, 4, 8, 16, 64, 256)]
	Markdown.parse(join([header, sep, rows...], "\n"))
end

# ╔═╡ d08dd332-e4be-11f1-a1b1-b1da5f3dfb79
md"""
Even 5 % serial code limits you to a 20× speedup, no matter how many cores you have.
## Multithreading

Julia starts with **one thread** by default. Start it with more threads using

```
julia --threads=auto      # or: julia -t 4
```

or set the environment variable `JULIA_NUM_THREADS`. Pluto starts each notebook with several threads by default.
"""

# ╔═╡ d08dd346-e4be-11f1-8c60-53a8de58b42a
Threads.nthreads()

# ╔═╡ d08dd378-e4be-11f1-8846-6d9596695616
md"""
!!! warning
    If this shows `1`, the parallel examples below still run, but you will not see a speedup.

### Tasks: `@spawn` and `fetch`

A **task** is a piece of work. `Threads.@spawn` starts a task on any free thread and returns immediately;
`fetch` waits for the result.
"""

# ╔═╡ d08dd3a0-e4be-11f1-bbf7-8fc0fce7701b
with_terminal() do
	@time t = Threads.@spawn begin
		sleep(1)
		3 + 3
	end
	@time println("result: ", fetch(t))
end

# ╔═╡ d08dd3be-e4be-11f1-bfe8-a13f7eca77b1
md"""
### Example: a multithreaded `map`

Spawn one task per element, then fetch all results:
"""

# ╔═╡ d08dd3dc-e4be-11f1-b87c-9910a4eac21d
function tmap(fn, itr)
	tasks = map(i -> Threads.@spawn(fn(i)), itr)
	return fetch.(tasks)
end

# ╔═╡ d08dd418-e4be-11f1-8c23-c5394acf0ae2
begin
	BLAS.set_num_threads(1)  # avoid competing with BLAS's own threads
	Ms = [rand(100, 100) for _ in 1:(4 * Threads.nthreads())]
	@assert tmap(svdvals, Ms) == map(svdvals, Ms)
	t_map  = @belapsed map(svdvals, $Ms)  seconds = 1
	t_tmap = @belapsed tmap(svdvals, $Ms) seconds = 1
	(serial = t_map, threaded = t_tmap, speedup = t_map / t_tmap)
end

# ╔═╡ d08dd436-e4be-11f1-8bcd-b91d4a678340
md"""
### Example: a parallel reduction with `@threads`

`Threads.@threads` splits the iterations of a loop between the threads. We split the data into one **chunk** per thread
(with `chunks` from ChunkSplitters.jl), sum each chunk on its own thread, and then add the partial sums.
"""

# ╔═╡ d08dd468-e4be-11f1-8dd8-456599b90032
function sum_threads(fn, data; nchunks = Threads.nthreads())
	psums = zeros(eltype(data), nchunks)
	Threads.@threads for (c, elements) in collect(enumerate(chunks(data; n = nchunks)))
		psums[c] = sum(fn, elements)
	end
	return sum(psums)
end

# ╔═╡ d08dd49a-e4be-11f1-b12f-71f4b2d7ab33
begin
	v = randn(2_000_000)
	t_sum  = @belapsed sum(sin, $v)          seconds = 1
	t_tsum = @belapsed sum_threads(sin, $v) seconds = 1
	(serial = t_sum, threaded = t_tsum, speedup = t_sum / t_tsum,
	 same_result = sum(sin, v) ≈ sum_threads(sin, v))
end

# ╔═╡ d08dd4c0-e4be-11f1-87ac-8f78aa5e651b
md"""
### The easy way: OhMyThreads.jl

[OhMyThreads.jl](https://github.com/JuliaFolds2/OhMyThreads.jl) has ready-made parallel versions of the
usual higher-order functions: `tmap`, `tforeach`, `tmapreduce`, `treduce`, and a `@tasks` loop macro.
It handles chunking and load balancing for you.
"""

# ╔═╡ d08dd4e0-e4be-11f1-8b11-5f39fead222d
OhMyThreads.tmapreduce(sin, +, v) ≈ sum(sin, v)

# ╔═╡ d08dd512-e4be-11f1-8a71-7d446e65d7e4
md"""
!!! tip "Is it always worth it?"
    Starting a task costs about a microsecond. If the work per task is tiny (adding two numbers),
    the threaded version is **slower**. Give every task enough work, for example by using chunks.

### Data races

When two tasks update the same memory without coordination, updates get lost.
`a.x += 1` is really three steps: *read* `a.x`, add 1, *write* `a.x`. Another task can write in between.
"""

# ╔═╡ d08dd544-e4be-11f1-9830-597234263d5a
begin
	mutable struct BrokenCounter
		x::Int
	end
	mutable struct AtomicCounter
		@atomic x::Int
	end
end

# ╔═╡ d08dd58a-e4be-11f1-ae2c-17f46b9dbe96
let
	ntasks, nincrements = 8, 100_000
	broken, atomic = BrokenCounter(0), AtomicCounter(0)
	@sync for _ in 1:ntasks
		Threads.@spawn for _ in 1:nincrements
			broken.x += 1           # data race!
			@atomic atomic.x += 1   # read-add-write as one indivisible operation
			GC.safepoint()
		end
	end
	(expected = ntasks * nincrements, broken = broken.x, atomic = atomic.x)
end

# ╔═╡ d08dd5e4-e4be-11f1-9554-bf635f119c8a
md"""
!!! note
    With more than one thread, `broken` is (usually) smaller than expected. Fixes:
    atomics (`@atomic`), locks (`lock(l) do … end`), or, best, **no shared state**: give every task its own data
    and combine the results at the end, like `sum_threads` above.

## GPUs and KernelAbstractions.jl

Julia compiles your code for GPUs directly. Every vendor has a package:
[CUDA.jl](https://github.com/JuliaGPU/CUDA.jl) (NVIDIA), [AMDGPU.jl](https://github.com/JuliaGPU/AMDGPU.jl),
[Metal.jl](https://github.com/JuliaGPU/Metal.jl) (Apple), [oneAPI.jl](https://github.com/JuliaGPU/oneAPI.jl) (Intel).

Two levels of programming:

- **Arrays:** `using CUDA; Y = CuArray(Y)`, then broadcasting, `map`, `sum`, … run on the GPU: `Y .= a .* X .+ Y`.
- **Kernels:** [KernelAbstractions.jl](https://github.com/JuliaGPU/KernelAbstractions.jl) lets you write one kernel
  that runs on **all** of these backends, and on the CPU.

A kernel describes the work of **one** element. You launch it over an index range (`ndrange`), and the backend runs
the elements in parallel.
"""

# ╔═╡ d08dd60c-e4be-11f1-8156-8b199ac352d6
@kernel function vadd_kernel!(c, @Const(a), @Const(b))
	i = @index(Global)
	@inbounds c[i] = a[i] + b[i]
end

# ╔═╡ d08dd63e-e4be-11f1-b919-499ae78a2889
let
	backend = CPU()  # on a GPU: CUDABackend(), ROCBackend(), MetalBackend(), oneAPIBackend()
	a = KernelAbstractions.allocate(backend, Float32, 1024)
	b = KernelAbstractions.allocate(backend, Float32, 1024)
	a .= 1; b .= 2
	c = similar(a)
	vadd_kernel!(backend)(c, a, b; ndrange = length(c))
	KernelAbstractions.synchronize(backend)  # kernel launches are asynchronous!
	all(==(3), c)
end

# ╔═╡ d08e69c8-e4be-11f1-9b67-8fd571811350
md"""
On a machine with a GPU, only the backend changes. A common pattern is to choose it at run time:

```julia
using KernelAbstractions
using CUDA        # or AMDGPU, Metal, oneAPI

backend = CUDA.functional() ? CUDABackend() : CPU()
a = KernelAbstractions.zeros(backend, Float32, 1024)
vadd_kernel!(backend)(c, a, b; ndrange = length(c))
```

`KernelAbstractions.get_backend(a)` returns the backend an array lives on, so library code can stay generic.

## Distributed computing with MPI.jl

To use more than one node you need distributed memory: separate processes that exchange **messages**.
[MPI.jl](https://github.com/JuliaParallel/MPI.jl) wraps the MPI standard. As in C or Fortran, the **same program**
runs on every process (*rank*). This cannot run inside Pluto, so here is a script:

```julia
# pi_mpi.jl: compute π = ∫₀¹ 4/(1+x²) dx, each rank sums every N-th term
using MPI
MPI.Init()
comm  = MPI.COMM_WORLD
rank  = MPI.Comm_rank(comm)
nproc = MPI.Comm_size(comm)

n = 50_000_000
s = 0.0
for i in (rank + 1):nproc:n
    x = (i - 0.5) / n
    s += 4 / (1 + x^2)
end
mypi = MPI.Reduce(s / n, +, comm; root = 0)   # any Julia function works as the operator
rank == 0 && println("π ≈ ", mypi, ", error ", mypi - π)
```

Run it with 4 processes:

```
julia> using MPI; MPI.install_mpiexecjl()   # once
shell> mpiexecjl --project=. -n 4 julia pi_mpi.jl
```

Send/receive (`MPI.Send`, `MPI.Recv!`), non-blocking (`MPI.Isend`), and collectives (`MPI.Bcast!`, `MPI.Allreduce`, …)
work on Julia arrays directly, including GPU arrays with a GPU-aware MPI.

On your laptop, MPI.jl installs its own MPICH. On a cluster, use the **system MPI** so you get the fast network:

```julia
using MPIPreferences
MPIPreferences.use_system_binary()   # once per project, writes LocalPreferences.toml
```

## Julia on an HPC cluster

- **Installing:** use the cluster's `module load julia` if it is recent, otherwise juliaup in your home directory.
- **Packages:** put the depot on a file system with enough space and inodes: `export JULIA_DEPOT_PATH=/work/<user>/.julia`.
  Precompile on the login node (`julia --project -e 'using Pkg; Pkg.instantiate()'`), not in every job.
- **Threads:** `julia -t \$SLURM_CPUS_PER_TASK`, and pin them with [ThreadPinning.jl](https://github.com/carstenbauer/ThreadPinning.jl) (Linux): `pinthreads(:cores)`.
- **Slurm job script:**

```bash
#!/bin/bash
#SBATCH --nodes=2
#SBATCH --ntasks-per-node=4
#SBATCH --cpus-per-task=16
#SBATCH --time=00:30:00
export JULIA_DEPOT_PATH=/work/\$USER/.julia
srun julia --project -t \$SLURM_CPUS_PER_TASK pi_mpi.jl
```

- **Pluto on a compute node:** start `Pluto.run(port=1234, launch_browser=false)` in an interactive job
  and forward the port: `ssh -L 1234:<node>:1234 <login-node>`.

More tips for administrators and users: [juliahpc.github.io](https://juliahpc.github.io/).

## Where to go next

- **Exercise 5** (next): parallel π with threads, a chunked multithreaded `map`, and a KernelAbstractions kernel.
- [Research Software Engineering with Julia](https://vchuravy.dev/rse-course/): a full course that goes deeper into everything today: testing, reproducibility, GPUs, MPI, automatic differentiation.
- [Julia documentation](https://docs.julialang.org/), especially the [Performance Tips](https://docs.julialang.org/en/v1/manual/performance-tips/) and [Multi-Threading](https://docs.julialang.org/en/v1/manual/multi-threading/) chapters, and [Modern Julia Workflows](https://modernjuliaworkflows.org/).
- [Julia Discourse](https://discourse.julialang.org/): friendly place for questions.
- [Julia on HPC clusters](https://juliahpc.github.io/) and the [JuliaGPU](https://juliagpu.org/) pages.
- The fortnightly [Julia HPC community calls](https://julialang.org/community/#events).

**Thank you!** Questions?
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
BenchmarkTools = "6e4b80f9-dd63-53aa-95a3-0cdb28fa8baf"
ChunkSplitters = "ae650224-84b6-46f8-82ea-d812ca08434e"
KernelAbstractions = "63c18a36-062a-441e-b654-da1e3ab1ce7c"
LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
OhMyThreads = "67456a42-1dca-4109-a031-0a68de7e3ad5"
PlutoTeachingTools = "661c6b06-c737-4d37-b85c-46df65de6f69"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"

[compat]
BenchmarkTools = "~1.8.0"
ChunkSplitters = "~3.2.0"
KernelAbstractions = "~0.10.8"
OhMyThreads = "~0.8.9"
PlutoTeachingTools = "~0.5.0"
PlutoUI = "~0.7.83"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.4"
manifest_format = "2.1"
project_hash = "5f1df89ba337a9f31943c02e468675099a97c597"

[[deps.AbstractPlutoDingetjes]]
git-tree-sha1 = "e71ee7b4aa06b045259a7d6101e1cb45ad140bce"
registries = "General"
uuid = "6e696c72-6542-2067-7265-42206c756150"
version = "1.4.1"

[[deps.Accessors]]
deps = ["CompositionsBase", "ConstructionBase", "Dates", "InverseFunctions", "MacroTools"]
git-tree-sha1 = "8c0bc12397dabf5d2dfc4b5763ec463854cc44d3"
registries = "General"
uuid = "7d9f7c33-5ae7-4f3b-8dc6-eff91059b697"
version = "0.1.46"

    [deps.Accessors.extensions]
    AxisKeysExt = "AxisKeys"
    IntervalSetsExt = "IntervalSets"
    LinearAlgebraExt = "LinearAlgebra"
    StaticArraysExt = "StaticArrays"
    StructArraysExt = "StructArrays"
    TestExt = "Test"
    UnitfulExt = "Unitful"

    [deps.Accessors.weakdeps]
    AxisKeys = "94b1ba4f-4ee9-5380-92f1-94cde586c3c5"
    IntervalSets = "8197267c-284f-5f27-9208-e0e47529a953"
    LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"
    StructArrays = "09ab397b-f2b6-538f-b94a-2f83cf4a842a"
    Test = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
    Unitful = "1986cc42-f94f-5a68-af5c-568840ba703d"

[[deps.Adapt]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "eec8a0ad4e4b673afba213931504c360fffb8f97"
registries = "General"
uuid = "79e6a3ab-5dfb-504d-930d-738a2a938a0e"
version = "4.8.0"

    [deps.Adapt.extensions]
    AdaptSparseArraysExt = "SparseArrays"
    AdaptStaticArraysExt = "StaticArrays"

    [deps.Adapt.weakdeps]
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"

[[deps.ArgTools]]
uuid = "0dad84c5-d112-42e6-8d28-ef12dabb789f"
version = "1.1.2"

[[deps.Artifacts]]
uuid = "56f22d72-fd6d-98f1-02f0-08ddc0907c33"
version = "1.11.0"

[[deps.Atomix]]
deps = ["UnsafeAtomics"]
git-tree-sha1 = "0aa371c875e24cf773c87b2f50ab03e4545748af"
registries = "General"
uuid = "a9b6321e-bd34-4604-b9c9-b65b8de01458"
version = "1.7.0"

    [deps.Atomix.weakdeps]
    CUDA = "052768ef-5323-5732-b1bb-66c8b64840ba"
    CUDACore = "bd0ed864-bdfe-4181-a5ed-ce625a5fdea2"

[[deps.BangBang]]
deps = ["Accessors", "ConstructionBase", "InitialValues", "LinearAlgebra"]
git-tree-sha1 = "cceb62468025be98d42a5dc581b163c20896b040"
registries = "General"
uuid = "198e06fe-97b7-11e9-32a5-e1d131e6ad66"
version = "0.4.9"

    [deps.BangBang.extensions]
    BangBangChainRulesCoreExt = "ChainRulesCore"
    BangBangDataFramesExt = "DataFrames"
    BangBangStaticArraysExt = "StaticArrays"
    BangBangStructArraysExt = "StructArrays"
    BangBangTablesExt = "Tables"
    BangBangTypedTablesExt = "TypedTables"

    [deps.BangBang.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    DataFrames = "a93c6f00-e57d-5684-b7b6-d8193f3e46c0"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"
    StructArrays = "09ab397b-f2b6-538f-b94a-2f83cf4a842a"
    Tables = "bd369af6-aec1-5ad0-b16a-f7cc5008161c"
    TypedTables = "9d95f2ec-7b3d-5a63-8d20-e2491e220bb9"

[[deps.Base64]]
uuid = "2a0f44e3-6c83-55bd-87e4-b1978d98bd5f"
version = "1.11.0"

[[deps.BenchmarkTools]]
deps = ["Compat", "JSON", "Logging", "PrecompileTools", "Printf", "Profile", "Statistics", "UUIDs"]
git-tree-sha1 = "9670d3febc2b6da60a0ae57846ba74670290653f"
registries = "General"
uuid = "6e4b80f9-dd63-53aa-95a3-0cdb28fa8baf"
version = "1.8.0"

[[deps.CEnum]]
git-tree-sha1 = "389ad5c84de1ae7cf0e28e381131c98ea87d54fc"
registries = "General"
uuid = "fa961155-64e5-5f13-b03f-caf6b980ea82"
version = "0.5.0"

[[deps.ChunkSplitters]]
git-tree-sha1 = "1c52c8e2673edc030191177ff1aee42d25149acb"
registries = "General"
uuid = "ae650224-84b6-46f8-82ea-d812ca08434e"
version = "3.2.0"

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

[[deps.CompilerCaching]]
deps = ["LMDB", "SHA", "Scratch"]
git-tree-sha1 = "1de3647e392372f1a77e41ae705ceaa12473bc08"
registries = "General"
uuid = "9db33cc3-5358-4881-8759-fa4194144afd"
version = "0.5.3"

[[deps.CompilerSupportLibraries_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "e66e0078-7015-5450-92f7-15fbd957f2ae"
version = "1.5.5+2"

[[deps.CompositionsBase]]
git-tree-sha1 = "802bb88cd69dfd1509f6670416bd4434015693ad"
registries = "General"
uuid = "a33af91c-f02d-484b-be07-31d278c5ca2b"
version = "0.1.2"
weakdeps = ["InverseFunctions"]

    [deps.CompositionsBase.extensions]
    CompositionsBaseInverseFunctionsExt = "InverseFunctions"

[[deps.ConstructionBase]]
git-tree-sha1 = "b1bc10667320dd5367aff450a992c951ea38fbbc"
registries = "General"
uuid = "187b0558-2788-49d3-abe0-74a17ed4e7c9"
version = "1.6.1"

    [deps.ConstructionBase.extensions]
    ConstructionBaseIntervalSetsExt = "IntervalSets"
    ConstructionBaseLinearAlgebraExt = "LinearAlgebra"
    ConstructionBaseStaticArraysExt = "StaticArrays"

    [deps.ConstructionBase.weakdeps]
    IntervalSets = "8197267c-284f-5f27-9208-e0e47529a953"
    LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"

[[deps.Dates]]
deps = ["Printf"]
uuid = "ade2ca70-3891-5945-98fb-dc099432e06a"
version = "1.11.0"

[[deps.Downloads]]
deps = ["ArgTools", "FileWatching", "LibCURL", "NetworkOptions"]
uuid = "f43a241f-c20a-4ad4-852c-f6b1247861c6"
version = "1.7.0"

[[deps.ExprTools]]
git-tree-sha1 = "d2e49e7efd29719d6f28b891b0e0e159daa9d2b4"
registries = "General"
uuid = "e2ba6199-217a-4e67-a87a-7c52f15ade04"
version = "0.1.11"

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

[[deps.GPUCompiler]]
deps = ["CompilerCaching", "ExprTools", "InteractiveUtils", "LLVM", "Libdl", "Logging", "PrecompileTools", "Preferences", "REPL", "ScopedValues", "TOML", "Tracy", "UUIDs", "tree_sitter_gcn_jll", "tree_sitter_llvm_jll", "tree_sitter_ptx_jll", "tree_sitter_spirv_jll"]
git-tree-sha1 = "2ebb90ad412f606dd93ced5440dc653c955b25f6"
registries = "General"
uuid = "61eb1bfa-7361-4325-ad38-22787b887f55"
version = "2.23.4"

    [deps.GPUCompiler.extensions]
    CthulhuExt = "Cthulhu"
    HighlightsExt = "Highlights"

    [deps.GPUCompiler.weakdeps]
    AMDGPU_LLVM_Backend_jll = "cc5c0156-bd05-5a77-8a68-bb0aafb29019"
    Cthulhu = "f68482b8-f384-11e8-15f7-abe071a5a75f"
    Highlights = "eafb193a-b7ab-5a9e-9068-77385905fa72"
    LLVMDowngrader_jll = "f52de702-fb25-5922-94ba-81dd59b07444"
    NVPTX_LLVM_Backend_jll = "ef6e0fe3-e6ef-59c0-bde6-4989574699e0"
    SPIRV_LLVM_Backend_jll = "4376b9bf-cff8-51b6-bb48-39421dff0d0c"
    SPIRV_LLVM_Translator_jll = "4a5d46fc-d8cf-5151-a261-86b458210efb"

[[deps.GPUToolbox]]
git-tree-sha1 = "5d825bab8a72d96e350e47e30616cf6a4b02fb49"
registries = "General"
uuid = "096a3bc2-3ced-46d0-87f4-dd12716f4bfc"
version = "3.6.0"

[[deps.Ghostscript_jll]]
deps = ["Artifacts", "JLLWrappers", "JpegTurbo_jll", "Libdl", "Zlib_jll"]
git-tree-sha1 = "38044a04637976140074d0b0621c1edf0eb531fd"
registries = "General"
uuid = "61579ee1-b43e-5ca0-a5da-69d92c66a64b"
version = "9.55.1+0"

[[deps.HashArrayMappedTries]]
git-tree-sha1 = "2eaa69a7cab70a52b9687c8bf950a5a93ec895ae"
registries = "General"
uuid = "076d061b-32b6-4027-95e0-9a2c6f6d7e74"
version = "0.2.0"

[[deps.Hwloc_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "XML2_jll", "Xorg_libpciaccess_jll"]
git-tree-sha1 = "932a629d1aaabb9d904f50d105bb3463b49adb1d"
registries = "General"
uuid = "e33a78d0-f292-5ffc-b300-72abe9b543c8"
version = "2.16.0+0"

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

[[deps.InitialValues]]
git-tree-sha1 = "4da0f88e9a39111c2fa3add390ab15f3a44f3ca3"
registries = "General"
uuid = "22cec73e-a1b8-11e9-2c92-598750a2cf9c"
version = "0.3.1"

[[deps.InteractiveUtils]]
deps = ["Markdown"]
uuid = "b77e0a4c-d291-57a0-90e8-8db25a27a240"
version = "1.11.0"

[[deps.InverseFunctions]]
git-tree-sha1 = "5cc6ad3e2bfc75a11eed92632ee341d37f4a4536"
registries = "General"
uuid = "3587e190-3f89-42d0-90ee-14403ec27112"
version = "0.1.18"
weakdeps = ["Dates", "Test"]

    [deps.InverseFunctions.extensions]
    InverseFunctionsDatesExt = "Dates"
    InverseFunctionsTestExt = "Test"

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

[[deps.KernelAbstractions]]
deps = ["Adapt", "Atomix", "GPUCompiler", "GPUToolbox", "KernelInterface", "LLVM", "MacroTools", "PrecompileTools", "Printf", "Random", "Random123", "RandomNumbers", "SPIRVIntrinsics", "SPIRV_LLVM_Backend_jll", "SPIRV_Tools_jll", "StaticArraysCore", "ThreadTeams", "UnsafeAtomics", "pocl_standalone_jll"]
git-tree-sha1 = "33ee3c9dc4b275a979c8b1ce90b912d70be35ea7"
registries = "General"
uuid = "63c18a36-062a-441e-b654-da1e3ab1ce7c"
version = "0.10.8"

    [deps.KernelAbstractions.extensions]
    AMDGPUExt = "AMDGPU"
    EnzymeExt = "EnzymeCore"
    LinearAlgebraExt = "LinearAlgebra"
    MetalExt = "Metal"
    SparseArraysExt = "SparseArrays"
    StaticArraysExt = "StaticArrays"
    oneAPIExt = "oneAPI"

    [deps.KernelAbstractions.weakdeps]
    AMDGPU = "21141c5a-9bdb-4563-92ae-f87d6854732e"
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"
    LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
    Metal = "dde4c033-4e86-420c-a63e-0dd931031962"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"
    oneAPI = "8f75cd03-7ff8-4ecb-9b8f-daf728133b1b"

[[deps.KernelInterface]]
git-tree-sha1 = "626abe5ae4c64c2e5600078962d67bbfab983ce3"
registries = "General"
uuid = "4ee993da-d684-4d17-a7dd-4e58e78d92bf"
version = "0.4.6"

[[deps.LLVM]]
deps = ["CEnum", "LLVMExtra_jll", "Libdl", "PrecompileTools", "Preferences", "Printf", "ScopedValues", "Unicode"]
git-tree-sha1 = "cbb4c47c69648d9f80d01001111d942e0d11337a"
registries = "General"
uuid = "929cbde3-209d-540e-8aea-75f648917ca0"
version = "10.5.1"

    [deps.LLVM.extensions]
    BFloat16sExt = "BFloat16s"

    [deps.LLVM.weakdeps]
    BFloat16s = "ab4f0b2a-ad5b-11e8-123f-65d77653426b"

[[deps.LLVMExtra_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "TOML"]
git-tree-sha1 = "13ddec415e5875204f0314bff5d8b82a9c1d8b2a"
registries = "General"
uuid = "dad2f222-ce93-54a1-a47d-0025e8a3acab"
version = "0.0.57+0"

[[deps.LLVMOpenMP_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e5b100780d4d30d63b4618d7930d48af409c1772"
registries = "General"
uuid = "1d63c593-3942-5779-bab2-d838dc0a180e"
version = "23.1.1+0"

[[deps.LMDB]]
deps = ["CEnum", "LMDB_jll"]
git-tree-sha1 = "84e5cba87693714bfd67f589a91f24a996ff3e69"
registries = "General"
uuid = "11f193de-5e89-5f17-923a-7d207d56daf9"
version = "3.0.1"

[[deps.LMDB_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "196c962b4d66b978b9be1e15e4e1d53441d5f028"
registries = "General"
uuid = "6206cf0b-f360-5984-af49-5437264c140e"
version = "1.0.3+0"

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

[[deps.LazyJLLWrappers]]
deps = ["Artifacts", "Libdl", "Pkg", "Preferences", "TOML"]
git-tree-sha1 = "4753919f2a12d14862eab9e4e4cfa2ed08af48d3"
registries = "General"
uuid = "21706172-204c-4d4f-5420-656854206f44"
version = "1.2.7"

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

[[deps.LibTracyClient_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "d4e20500d210247322901841d4eafc7a0c52642d"
registries = "General"
uuid = "ad6e5548-8b26-5c9f-8ef3-ef0ad883f3a5"
version = "0.13.1+0"

[[deps.Libdl]]
uuid = "8f399da3-3557-5675-b5ff-fb832c97cbdb"
version = "1.11.0"

[[deps.Libiconv_jll]]
deps = ["Artifacts", "LazyJLLWrappers", "Libdl"]
git-tree-sha1 = "7b395350a0ba7cf31fd533af9f59ebc8eb144e08"
registries = "General"
uuid = "94ce4f54-9a6c-5748-9c1c-f9c7231a4531"
version = "1.18.1"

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

[[deps.OhMyThreads]]
deps = ["BangBang", "ChunkSplitters", "ScopedValues", "StableTasks", "TaskLocalValues"]
git-tree-sha1 = "a73a90d87e3f941f5084d34d56934c2fb59dd9b1"
registries = "General"
uuid = "67456a42-1dca-4109-a031-0a68de7e3ad5"
version = "0.8.9"

    [deps.OhMyThreads.extensions]
    MarkdownExt = "Markdown"
    ProgressMeterExt = "ProgressMeter"

    [deps.OhMyThreads.weakdeps]
    Markdown = "d6f4376e-aef5-505a-96c1-9c027394607a"
    ProgressMeter = "92933f4c-e287-5a05-a399-4b506db050ca"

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

[[deps.REPL]]
deps = ["Base64", "Dates", "FileWatching", "InteractiveUtils", "JuliaSyntaxHighlighting", "Markdown", "Sockets", "StyledStrings", "Unicode"]
uuid = "3fa0cd96-eef1-5676-8a61-b3b8758bbffb"
version = "1.11.0"

[[deps.Random]]
deps = ["SHA"]
uuid = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
version = "1.11.0"

[[deps.Random123]]
deps = ["Random", "RandomNumbers"]
git-tree-sha1 = "dbe5fd0b334694e905cb9fda73cd8554333c46e2"
registries = "General"
uuid = "74087812-796a-5b5d-8853-05524746bad3"
version = "1.7.1"

[[deps.RandomNumbers]]
deps = ["Random"]
git-tree-sha1 = "c6ec94d2aaba1ab2ff983052cf6a606ca5985902"
registries = "General"
uuid = "e6cf234a-135c-5ec9-84dd-332b85af5143"
version = "1.6.0"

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

[[deps.SLEEF_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "JLLWrappers", "LLVMOpenMP_jll", "Libdl"]
git-tree-sha1 = "e917bfc9d0aabb490b94bce45c700781ce47c65e"
registries = "General"
uuid = "63e82ce6-3d80-5af4-a84c-484b71ab98bb"
version = "3.9.0+2"

[[deps.SPIRVIntrinsics]]
deps = ["GPUToolbox", "LLVM", "UnsafeAtomics"]
git-tree-sha1 = "2ee2b6f667d53d1f03079ce7179f7de7ef5058b7"
registries = "General"
uuid = "71d1d633-e7e8-4a92-83a1-de8814b09ba8"
version = "1.6.0"

    [deps.SPIRVIntrinsics.extensions]
    SPIRVIntrinsicsSIMDExt = "SIMD"
    SPIRVIntrinsicsSIMDSpecialFunctionsExt = ["SIMD", "SpecialFunctions"]
    SPIRVIntrinsicsSpecialFunctionsExt = "SpecialFunctions"

    [deps.SPIRVIntrinsics.weakdeps]
    GPUCompiler = "61eb1bfa-7361-4325-ad38-22787b887f55"
    SIMD = "fdea26ae-647d-5447-a871-4b548cad5224"
    SpecialFunctions = "276daf66-3868-5448-9aa4-cd146d93841b"

[[deps.SPIRV_LLVM_Backend_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "b277c67df09ba43963be35adc4acf6b6262a9066"
registries = "General"
uuid = "4376b9bf-cff8-51b6-bb48-39421dff0d0c"
version = "23.1.4+5"

[[deps.SPIRV_Tools_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "783c358eff59056d7e703a644f5179270c43226a"
registries = "General"
uuid = "6ac6d60f-d740-5983-97d7-a4482c0689f4"
version = "2025.4.0+0"

[[deps.ScopedValues]]
deps = ["HashArrayMappedTries", "Logging"]
git-tree-sha1 = "67a144433c4ce877ee6d1ada69a124d6b1ecf7be"
registries = "General"
uuid = "7e506255-f358-4e82-b7e4-beb19740aa63"
version = "1.6.2"

[[deps.Scratch]]
deps = ["Dates"]
git-tree-sha1 = "9b81b8393e50b7d4e6d0a9f14e192294d3b7c109"
registries = "General"
uuid = "6c6a2e73-6563-6170-7368-637461726353"
version = "1.3.0"

[[deps.Serialization]]
uuid = "9e88b42a-f829-5b0c-bbe9-9e923198166b"
version = "1.11.0"

[[deps.Sockets]]
uuid = "6462fe0b-24de-5631-8697-dd941f90decc"
version = "1.11.0"

[[deps.StableTasks]]
git-tree-sha1 = "c4f6610f85cb965bee5bfafa64cbeeda55a4e0b2"
registries = "General"
uuid = "91464d47-22a1-43fe-8b7f-2d57ee82463f"
version = "0.1.7"

[[deps.StaticArraysCore]]
git-tree-sha1 = "bf7e2d0d9ed9ac2a652fd598c0f784910cc759f2"
registries = "General"
uuid = "1e83bf80-4336-4d27-bf5d-d5a4f845583c"
version = "1.4.5"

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

[[deps.TaskLocalValues]]
git-tree-sha1 = "67e469338d9ce74fc578f7db1736a74d93a49eb8"
registries = "General"
uuid = "ed4db957-447d-4319-bfb6-7fa9ae7ecf34"
version = "0.1.3"

[[deps.Test]]
deps = ["InteractiveUtils", "Logging", "Random", "Serialization"]
uuid = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
version = "1.11.0"

[[deps.ThreadTeams]]
deps = ["ScopedValues"]
git-tree-sha1 = "8c7b37db670022a04816602587e99f27ee321f40"
registries = "General"
uuid = "100744f9-5cbb-42a9-938e-f15a20f71997"
version = "2.0.0"

    [deps.ThreadTeams.extensions]
    ThreadTeamsEnzymeCoreExt = "EnzymeCore"

    [deps.ThreadTeams.weakdeps]
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"

[[deps.Tracy]]
deps = ["ExprTools", "LibTracyClient_jll", "Libdl"]
git-tree-sha1 = "73e3ff50fd3990874c59fef0f35d10644a1487bc"
registries = "General"
uuid = "e689c965-62c8-4b79-b2c5-8359227902fd"
version = "0.1.6"

    [deps.Tracy.extensions]
    TracyProfilerExt = "TracyProfiler_jll"

    [deps.Tracy.weakdeps]
    TracyProfiler_jll = "0c351ed6-8a68-550e-8b79-de6f926da83c"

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

[[deps.UnsafeAtomics]]
deps = ["LLVM"]
git-tree-sha1 = "74ac5e0e702972da953ffc981094617070be582d"
registries = "General"
uuid = "013be700-e6cd-48c3-b4a1-df204f14c38f"
version = "0.4.0"
weakdeps = ["GPUCompiler"]

    [deps.UnsafeAtomics.extensions]
    UnsafeAtomicsGPUCompilerExt = "GPUCompiler"

[[deps.XML2_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Libiconv_jll", "Zlib_jll"]
git-tree-sha1 = "b826aedca5fce2e3c91904e338c279e5c1a2da74"
registries = "General"
uuid = "02c8fc9c-b97f-50b9-bbe4-9be30ff0a78a"
version = "2.15.4+0"

[[deps.Xorg_libpciaccess_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "58972370b81423fc546c56a60ed1a009450177c3"
registries = "General"
uuid = "a65dc6b1-eb27-53a1-bb3e-dea574b5389e"
version = "0.19.0+0"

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

[[deps.pocl_standalone_jll]]
deps = ["Artifacts", "Hwloc_jll", "JLLWrappers", "Libdl", "SLEEF_jll", "Zstd_jll"]
git-tree-sha1 = "810c85e4c782dabe1f43cc43e3b9961265194d4d"
registries = "General"
uuid = "54f56a70-6062-5590-a942-1226658f6c83"
version = "7.2.3+9"

[[deps.tree_sitter_gcn_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "7aea9f731552967bda93cb7cbf6925de65bc38d5"
registries = "General"
uuid = "8b5cbfcf-8811-596e-8e87-0e51e05ee4b2"
version = "0.1.0+0"

[[deps.tree_sitter_llvm_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "2fb7d0e3a8abf532fa922766ca130bf814df1e70"
registries = "General"
uuid = "44208993-ee63-5069-9443-8e43b04a9b30"
version = "1.1.0+0"

[[deps.tree_sitter_ptx_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e6ad264eebe3e34f03bca6b5e811d80e0f4797a2"
registries = "General"
uuid = "71e3f6e6-c059-5e7c-a2f2-d560fdad7ce5"
version = "0.1.0+0"

[[deps.tree_sitter_spirv_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "7d8c03949bab84b23fe0500d89979e786d54a653"
registries = "General"
uuid = "f0e86581-c468-54df-a4de-3266e11a3c86"
version = "0.1.0+0"

[registries.General]
url = "https://github.com/JuliaRegistries/General.git"
uuid = "23338594-aafe-5451-b93e-139f81909106"
"""

# ╔═╡ Cell order:
# ╟─d08c56c4-e4be-11f1-b8e5-f986c54f8060
# ╠═d08d2c0c-e4be-11f1-a1d6-91f760cf520a
# ╟─d08dd17a-e4be-11f1-9c1b-59ec9f0e903b
# ╟─d08dd1d4-e4be-11f1-aff1-55dd79c0676c
# ╠═d08dd206-e4be-11f1-ad65-97260fb9212f
# ╟─d08dd256-e4be-11f1-beaa-776fef6ad046
# ╠═d08dd274-e4be-11f1-91b4-ddfe63982c23
# ╟─d08dd2c6-e4be-11f1-ae5f-09eca727c095
# ╟─d08dd2f8-e4be-11f1-922b-ef6daf22fed5
# ╟─d08dd332-e4be-11f1-a1b1-b1da5f3dfb79
# ╠═d08dd346-e4be-11f1-8c60-53a8de58b42a
# ╟─d08dd378-e4be-11f1-8846-6d9596695616
# ╠═d08dd3a0-e4be-11f1-bbf7-8fc0fce7701b
# ╟─d08dd3be-e4be-11f1-bfe8-a13f7eca77b1
# ╠═d08dd3dc-e4be-11f1-b87c-9910a4eac21d
# ╠═d08dd418-e4be-11f1-8c23-c5394acf0ae2
# ╟─d08dd436-e4be-11f1-8bcd-b91d4a678340
# ╠═d08dd468-e4be-11f1-8dd8-456599b90032
# ╠═d08dd49a-e4be-11f1-b12f-71f4b2d7ab33
# ╟─d08dd4c0-e4be-11f1-87ac-8f78aa5e651b
# ╠═d08dd4e0-e4be-11f1-8b11-5f39fead222d
# ╟─d08dd512-e4be-11f1-8a71-7d446e65d7e4
# ╠═d08dd544-e4be-11f1-9830-597234263d5a
# ╠═d08dd58a-e4be-11f1-ae2c-17f46b9dbe96
# ╟─d08dd5e4-e4be-11f1-9554-bf635f119c8a
# ╠═d08dd60c-e4be-11f1-8156-8b199ac352d6
# ╠═d08dd63e-e4be-11f1-b919-499ae78a2889
# ╟─d08e69c8-e4be-11f1-9b67-8fd571811350
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
