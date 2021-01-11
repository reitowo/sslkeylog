# SPDX-FileCopyrightText: 2021 Nicolás Alvarez <nicolas.alvarez@gmail.com>
#
# SPDX-License-Identifier: GPL-2.0-or-later

FROM debian:stable

RUN useradd --create-home user

RUN apt-get update && apt-get install -y eatmydata apt-utils
RUN eatmydata apt-get install -y git curl xz-utils ninja-build python3 python3-yaml python3-regex libtinfo5

USER user
WORKDIR /home/user

RUN curl -L https://github.com/sbingner/llvm-project/releases/download/v10.0.0-1/linux-ios-arm64e-clang-toolchain.tar.lzma | tar xJ && \
    rm -f ios-arm64e-clang-toolchain/lib/*.a

RUN git clone https://github.com/DragonBuild/dragon && \
    cd dragon && \
    git submodule update --init --recursive && \
    rm -rf .git

COPY dragongen-clang-triple.diff .
RUN patch -p1 -d dragon/DragonGen < dragongen-clang-triple.diff
