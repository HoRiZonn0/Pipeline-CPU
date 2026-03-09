#!/usr/bin/env bash

mkdir -p build
sudo docker run --rm \
  -v "$PWD":/work/arch-framework-sp26 \
  -v "$PWD/build":/work/arch-framework-sp26/build \
  git.zju.edu.cn:5050/zju-arch/arch-sp26/sim-check:latest \
  sim_checker --config /work/arch-framework-sp26/config.toml
