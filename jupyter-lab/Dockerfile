ARG TARGET=julia

##############
# Stage base #
##############

FROM registry.access.redhat.com/ubi10/ubi-minimal AS base

USER root
WORKDIR /tmp/

ENV PATH=$PATH:/opt/conda/bin/
ARG CONDA_PLUGINS_AUTO_ACCEPT_TOS=true

RUN microdnf --assumeyes install \
        git-core \
        unzip zip tar gzip \
        findutils dos2unix \
        shadow-utils procps-ng \
        && \
    microdnf clean all

RUN curl --fail --remote-name https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-$(uname -m).sh && \
    bash Miniconda3-latest-Linux-$(uname -m).sh -b -p /opt/conda && \
    rm Miniconda3-latest-Linux-$(uname -m).sh && \
    conda clean --all --yes && \
    conda info

RUN conda install --yes \
        jupyterlab \
        jupyterhub-singleuser \
        nb_conda_kernels \
        && \
    conda clean --all --yes && \
    jupyter --version && \
    jupyterhub --version

EXPOSE 8888/tcp
ENTRYPOINT ["jupyterhub-singleuser"]
CMD []

RUN useradd --uid 1000 --gid 100 --create-home --no-user-group jovyan
VOLUME /home/jovyan/work
USER jovyan
WORKDIR /home/jovyan/

###################
# Development C++ #
###################

FROM base AS devcpp

USER root
WORKDIR /tmp/

RUN microdnf --assumeyes install \
        gcc gcc-c++ gdb make cmake \
        clang \
        strace \
        && \
    microdnf --assumeyes remove python-unversioned-command && \
    microdnf clean all

USER jovyan
WORKDIR /home/jovyan/

##################
# Stage anaconda #
##################

FROM base AS anaconda

RUN conda create --yes --name Anaconda anaconda && \
    conda install --name Anaconda --yes \
        gurobi::gurobi \
        ibmdecisionoptimization::cplex \
        fico-xpress::xpress \
        && \
    conda clean --all --yes && \
    test -d /home/jovyan/.conda/envs/Anaconda && \
    conda env list

###################
# Stage juliabase #
###################

FROM base AS juliabase

USER root
WORKDIR /tmp/

## https://github.com/JuliaCI/julia-buildkite/blob/main/utilities/build_envs.sh
## CPU_TARGET="generic;cortex-a76,clone_all"
## CPU_TARGET="generic;sandybridge,-xsaveopt,clone_all;haswell,-rdrnd,base(1);x86-64-v4,-rdrnd,base(1)"

ARG JULIA_CPU_TARGET=native
# renovate: datasource=github-releases depName=JuliaLang/julia extractVersion=^v(?<version>\d+\.\d+)\.\d+$
ARG JULIA_VERSION=1.13

RUN if [ "$(uname -m)" = "x86_64" ]; then \
        JULIA_URL=https://julialang-s3.julialang.org/bin/linux/x64/${JULIA_VERSION} ;\
    else \
        JULIA_URL=https://julialang-s3.julialang.org/bin/linux/$(uname -m)/${JULIA_VERSION} ;\
    fi && \
    JULIA_FILE=julia-${JULIA_VERSION}-latest-linux-$(uname -m).tar.gz && \
    mkdir /opt/julia-${JULIA_VERSION} && \
    echo ${JULIA_URL}/${JULIA_FILE} && \
    curl --fail --location --remote-name ${JULIA_URL}/${JULIA_FILE} && \
    tar xzf ${JULIA_FILE} -C /opt/julia-${JULIA_VERSION} --strip-components=1 && \
    rm ${JULIA_FILE} && \
    ln --symbolic /opt/julia-${JULIA_VERSION}/bin/julia /usr/local/bin/julia && \
    julia --version

USER jovyan
WORKDIR /home/jovyan/

RUN julia --threads auto --eval "using InteractiveUtils; versioninfo(); @ccall jl_dump_host_cpu()::Cvoid"
RUN julia --threads auto --eval "import Pkg; Pkg.add(\"IJulia\")"

COPY setupAMPL.sh  /opt/
COPY setupORlib.sh /opt/
COPY setupPkg.jl   /opt/
COPY setupCUDA.jl  /opt/

###############
# Stage julia #
###############

FROM juliabase AS julia

RUN julia --threads auto --eval "using InteractiveUtils; versioninfo(); @ccall jl_dump_host_cpu()::Cvoid"
RUN sh /opt/setupORlib.sh
RUN julia --threads auto /opt/setupPkg.jl

###################
# Stage juliacuda #
###################

FROM juliabase AS juliacuda

ARG JULIA_CPU_TARGET=native
# renovate: datasource=custom.julia-jll-artifacts depName=CUDA_Runtime_jll extractVersion=^cuda\s=\s"(?<version>\d+\.\d+)"$
ARG CUDA_RUNTIME_VER=13.5
# renovate: datasource=custom.julia-jll-artifacts depName=CUDA_Compiler_jll extractVersion=^cuda\s=\s"(?<version>\d+\.\d+)"$
ARG CUDA_COMPILER_VER=13.5

RUN julia --threads auto --eval "using InteractiveUtils; versioninfo(); @ccall jl_dump_host_cpu()::Cvoid"
RUN julia --threads auto /opt/setupCUDA.jl

#################
# Stage $TARGET #
#################

FROM ${TARGET} AS final
