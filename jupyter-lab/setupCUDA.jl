import Pkg

# LocalPreferences
filelp = joinpath(homedir(), ".julia/environments")
filelp = joinpath(filelp, "v\$(Base.VERSION.major).\$(Base.VERSION.minor)")
mkpath(filelp)
filelp = joinpath(filelp, "LocalPreferences.toml")
write(filelp, "[CUDA_Runtime_jll]\nversion = \"${CUDA_RUNTIME_VER}\"\n\n[CUDA_Compiler_jll]\nversion = \"${CUDA_COMPILER_VER}\"\n")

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
