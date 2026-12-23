# The build stage only produces WASM/HTML/JS, which is platform-independent,
# so compile it once on the runner's native platform instead of under QEMU.
FROM --platform=$BUILDPLATFORM debian:bookworm AS build
LABEL org.opencontainers.image.authors="chris@hardc0re.org.uk"

ARG DEBIAN_FRONTEND=noninteractive
ARG BINARY_ARTIFACTS=https://phoboslab.org/files/wipeout-data-v01.zip

ENV BUILD_OUTPUT_PATH=/output

RUN mkdir /output

RUN apt update && apt install -y \
    git \
    make \
    libx11-dev \
    libxcursor-dev \
    libxi-dev \
    libasound2-dev \
    ca-certificates \
    unzip \
    sed \
    p7zip-full \
    emscripten \
    coffeescript \
    xz-utils \
    wget \
    --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*

# Copy the Wipeout binary artifacts (these never change, so keep them above the
# upstream commit ARG and they stay cached between builds)
RUN cd /tmp \
    && wget $BINARY_ARTIFACTS \
    && unzip wipeout*.zip -d wipeout

# The upstream commit to build. Declared here so a new commit invalidates the
# cache from this point onwards only (apt + data download stay cached).
ARG UPSTREAM_SHA=master

RUN git clone https://github.com/phoboslab/wipeout-rewrite.git /wipeout-rewrite \
    && cd /wipeout-rewrite \
    && git checkout "${UPSTREAM_SHA}" \
    && cp -r /tmp/wipeout/* /wipeout-rewrite

# Build the WASM code. Debian's emscripten defaults to a fixed 16MB initial
# heap, which upstream's static data has outgrown ("initial memory too small"),
# so raise it. ALLOW_MEMORY_GROWTH (set upstream) still lets it grow from here.
RUN cd /wipeout-rewrite \
    && EMCC_CFLAGS="-sINITIAL_MEMORY=33554432" make wasm

# Arrange build outputs into /output directory
RUN cp /wipeout-rewrite/build/wasm/* /output \
    && cp /wipeout-rewrite/src/wasm-index.html /output/index.html \
    && cp -r /wipeout-rewrite/wipeout /output

FROM nginx:mainline-alpine-slim
ARG UPSTREAM_SHA=master
LABEL org.opencontainers.image.authors="chris@hardc0re.org.uk"
LABEL org.opencontainers.image.version="${UPSTREAM_SHA}"
LABEL org.opencontainers.image.source="https://github.com/phoboslab/wipeout-rewrite"
LABEL org.opencontainers.image.revision="${UPSTREAM_SHA}"

COPY --from=build /output /usr/share/nginx/html

ENV ROOT_WWW_PATH=/usr/share/nginx/html

WORKDIR ${ROOT_WWW_PATH}
