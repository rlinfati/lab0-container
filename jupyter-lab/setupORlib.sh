#!/bin/sh

set -ex

if [ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" = "x86_64" ]; then
    CPLEX_VER=${CPLEX_VER:-22.1}
    GUROBI_VER=${GUROBI_VER:-14.0}
    XPRESS_VER=${XPRESS_VER:-9.8}
else true; fi

# renovate: datasource=conda depName=ibmdecisionoptimization/cplex extractVersion=^(?<version>\d+\.\d+)(?:\.\d+)*$
CPLEX_VER=${CPLEX_VER:-22.2}
# https://pypi.org/project/cplex/

# renovate: datasource=conda depName=gurobi/gurobi extractVersion=^(?<version>\d+\.\d+)(?:\.\d+)?$
GUROBI_VER=${GUROBI_VER:-14.0}
# https://pypi.org/project/gurobipy/

# renovate: datasource=conda depName=fico-xpress/xpress extractVersion=^(?<version>\d+\.\d+)(?:\.\d+)?$
XPRESS_VER=${XPRESS_VER:-9.9}
# https://pypi.org/project/xpress/
# https://pypi.org/project/xpresslibs/

export CONDA_PKGS_DIRS=$HOME/.orlibs/pkgsx/
conda create --yes --prefix $HOME/.orlibs/pycpx --no-deps ibmdecisionoptimization::cplex=${CPLEX_VER}
conda create --yes --prefix $HOME/.orlibs/pygrb --no-deps gurobi::gurobi=${GUROBI_VER}
conda create --yes --prefix $HOME/.orlibs/pyxpr --no-deps fico-xpress::xpress=${XPRESS_VER} fico-xpress::xpresslibs=${XPRESS_VER}
conda clean --all --yes
find $HOME/.orlibs/pycpx/ -type f -name libcplex\*   -ls
find $HOME/.orlibs/pygrb/ -type f -name libgurobi\*  -ls
find $HOME/.orlibs/pygrb/ -type f -name gurobi.lic   -ls
find $HOME/.orlibs/pyxpr/ -type f -name libxprs.\*   -ls
find $HOME/.orlibs/pyxpr/ -type f -name libxprl\*    -ls
find $HOME/.orlibs/pyxpr/ -type f -name \*xpauth.xpr -ls

SYSEXT=so
if [ $(uname -s) = "Darwin" ]; then
    SYSEXT=dylib
else true; fi

mkdir -p $HOME/.orlibs
ln -sf $HOME/.orlibs  $HOME/.orlibs/lib
ln -sf $HOME/.orlibs  $HOME/.orlibs/bin
find $HOME/.orlibs/pycpx/ -type f -name libcplex\*      -ls -exec cp {} $HOME/.orlibs/ \;
find $HOME/.orlibs/pygrb/ -type f -name libgurobi\*     -ls -exec cp {} $HOME/.orlibs/ \;
find $HOME/.orlibs/pygrb/ -type f -name gurobi.lic      -ls -exec cp {} $HOME/.orlibs/ \;
find $HOME/.orlibs/pyxpr/ -type f -name libxprs.\*      -ls -exec cp {} $HOME/.orlibs/libxprs.$SYSEXT \;
find $HOME/.orlibs/pyxpr/ -type f -name libxprl\*       -ls -exec cp {} $HOME/.orlibs/libxprl.$SYSEXT.x${XPRESS_VER} \;
find $HOME/.orlibs/pyxpr/ -type f -name \*xpauth.xpr    -ls -exec cp {} $HOME/.orlibs/xpauth.xpr \;

if [ "$(uname -s)" = "Darwin" ]; then
    mv $HOME/.orlibs/libxprl.$SYSEXT.x${XPRESS_VER} $HOME/.orlibs/libxprl.$SYSEXT
    codesign --display --verify --verbose -d $HOME/.orlibs/libcplex*  || true
    codesign --display --verify --verbose -d $HOME/.orlibs/libgurobi* || true
    codesign --display --verify --verbose -d $HOME/.orlibs/libxprs*   || true
    codesign --display --verify --verbose -d $HOME/.orlibs/libxprl*   || true
    if [ "$(uname -m)" = "x86_64" ]; then
        codesign --remove-signature $HOME/.orlibs/libcplex*           || true
        codesign --remove-signature $HOME/.orlibs/libgurobi*          || true
    else true; fi
else true; fi

conda remove --yes --prefix $HOME/.orlibs/pycpx --all
conda remove --yes --prefix $HOME/.orlibs/pygrb --all
conda remove --yes --prefix $HOME/.orlibs/pyxpr --all
conda clean --all --yes
rm -r $HOME/.orlibs/pkgsx/
find $HOME/.orlibs/

julia --eval "using InteractiveUtils; versioninfo(); @ccall jl_dump_host_cpu()::Cvoid"
julia --threads auto --eval "import Pkg; Pkg.add(\"MathOptInterface\")"

CPLEX_STUDIO_BINARIES=$HOME/.orlibs/ julia --eval "import Pkg; Pkg.add(\"CPLEX\"); Pkg.build(\"CPLEX\")"
GUROBI_HOME=$HOME/.orlibs/ GUROBI_JL_USE_GUROBI_JLL="false" julia --eval "import Pkg; Pkg.add(\"Gurobi\"); Pkg.build(\"Gurobi\")"
XPRESSDIR=$HOME/.orlibs/ julia --eval "import Pkg; Pkg.add(\"Xpress\"); Pkg.build(\"Xpress\")"

julia --eval "import CPLEX; @show CPLEX.libcplex; @show CPLEX._get_version_number()"
julia --eval "import Gurobi; @show Gurobi.libgurobi; @show Gurobi.GRB_VERSION_MAJOR, Gurobi.GRB_VERSION_MINOR, Gurobi.GRB_VERSION_TECHNICAL"
julia --eval "import Xpress; @show Xpress.libxprs; @show Xpress.get_version()"

GRB_LICENSE_FILE=$HOME/.orlibs/gurobi.lic julia --eval '
import CPLEX
CPLEX.Optimizer()

import Gurobi
envRP = Ref{Ptr{Gurobi.GRBenv}}(C_NULL)
ret = Gurobi.GRBemptyenvadvinternal(envRP, Cint(6),
    Gurobi.GRB_VERSION_MAJOR,
    Gurobi.GRB_VERSION_MINOR,
    Gurobi.GRB_VERSION_TECHNICAL,
    C_NULL, C_NULL, C_NULL, C_NULL, C_NULL, C_NULL, C_NULL)
ret != 0 && error("GRBemptyenvadvinternal ret = $ret")
envRP[] == C_NULL && error("GRBemptyenvadvinternal envRP[] == C_NULL")
GRBENV = Gurobi.Env(nothing; started = false)
Gurobi.GRBfreeenv(GRBENV.ptr_env)
GRBENV.ptr_env = envRP[]
ret = Gurobi.GRBstartenv(GRBENV.ptr_env)
Gurobi._check_ret(GRBENV, ret)
Gurobi.Optimizer(GRBENV)

import Xpress
Xpress.Optimizer()
'

exit 0
