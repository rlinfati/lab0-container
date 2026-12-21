import Pkg

# renovate: datasource=custom.julia-jll-artifacts depName=CUDA_Runtime_jll extractVersion=^cuda\s=\s"(?<version>\d+\.\d+)"$
CUDA_RUNTIME_VER = "13.5"
# renovate: datasource=custom.julia-jll-artifacts depName=CUDA_Compiler_jll extractVersion=^cuda\s=\s"(?<version>\d+\.\d+)"$
CUDA_COMPILER_VER = "13.5"

# LocalPreferences
filelp = joinpath(homedir(), ".julia/environments")
filelp = joinpath(filelp, "v$(Base.VERSION.major).$(Base.VERSION.minor)")
mkpath(filelp)
filelp = joinpath(filelp, "LocalPreferences.toml")
write(filelp, """
[CUDA_Runtime_jll]
version = "$CUDA_RUNTIME_VER"

[CUDA_Compiler_jll]
version = "$CUDA_COMPILER_VER"
""")

# CUDA_Runtime_jll
Pkg.add("CUDA_Runtime_jll")
import CUDA_Runtime_jll
@show CUDA_Runtime_jll.host_platform

# CUDA_Compiler_jll
Pkg.add("CUDA_Compiler_jll")
import CUDA_Compiler_jll
@show CUDA_Compiler_jll.host_platform

# CUDA
Pkg.add("CUDA")
import CUDA
CUDA.precompile_runtime()
