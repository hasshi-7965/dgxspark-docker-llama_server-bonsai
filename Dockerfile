ARG BASE_IMAGE=nvidia/cuda:13.0.0-devel-ubuntu24.04
FROM ${BASE_IMAGE} AS builder

LABEL org.opencontainers.image.title="llama-server with PrismML Q1_0_g128 support"
LABEL org.opencontainers.image.description="llama-server built from PrismML fork of llama.cpp for running Bonsai GGUF models"
LABEL org.opencontainers.image.source="https://github.com/PrismML-Eng/llama.cpp"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN for i in 1 2 3 4 5; do \
        apt-get update && break || { echo "Retry $i..."; sleep 10; }; \
    done \
    && apt-get install -y --no-install-recommends \
        git cmake build-essential ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Make CUDA driver stub available at link time (no real driver in build container)
RUN ln -sf /usr/local/cuda/lib64/stubs/libcuda.so /usr/lib/aarch64-linux-gnu/libcuda.so.1 \
    && ldconfig

ARG LLAMA_CPP_REF=prism
RUN git clone --depth 1 --branch "${LLAMA_CPP_REF}" \
        https://github.com/PrismML-Eng/llama.cpp /opt/llama.cpp

WORKDIR /opt/llama.cpp

RUN cmake -B build \
        -DGGML_CUDA=ON \
        -DCMAKE_BUILD_TYPE=Release \
    && cmake --build build -j"$(nproc)" --target llama-server

# --- runtime stage ---
FROM nvidia/cuda:13.0.0-runtime-ubuntu24.04

RUN for i in 1 2 3 4 5; do \
        apt-get update && break || { echo "Retry $i..."; sleep 10; }; \
    done \
    && apt-get install -y --no-install-recommends ca-certificates libgomp1 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /opt/llama.cpp/build/bin/llama-server /usr/local/bin/llama-server
# Copy shared libraries built by llama.cpp
COPY --from=builder /opt/llama.cpp/build/bin/*.so* /usr/local/lib/
RUN ldconfig

EXPOSE 8080

ENTRYPOINT ["llama-server"]
CMD ["-m", "/workspace/weights/prism-ml/Bonsai-8B-gguf/Bonsai-8B.gguf", \
     "--host", "0.0.0.0", \
     "--port", "8080", \
     "-ngl", "99"]
