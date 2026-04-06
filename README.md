# llama-server for Bonsai

[PrismML fork of llama.cpp](https://github.com/PrismML-Eng/llama.cpp) をベースにした、[Bonsai](https://huggingface.co/prism-ml/Bonsai-8B-gguf) GGUF モデル用の llama-server Docker イメージです。

Q1_0_g128 量子化をサポートする PrismML 版 llama.cpp をビルドし、OpenAI 互換 API を提供します。

## Requirements

- [NVIDIA DGX Spark](https://www.nvidia.com/en-us/products/dgx/spark/) (aarch64) またはそれに準ずる NVIDIA GPU 環境
- Docker + [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)
- CUDA 13.0 対応ドライバ

> **Note:** このイメージは DGX Spark (ARM64/aarch64) 向けにビルドされています。x86_64 環境で使用する場合は Dockerfile 内のスタブリンクパスの修正が必要です。

## Quick Start

### 1. モデルの配置

GGUF ファイルをホスト上の任意のディレクトリに配置します。

```bash
# 例: ~/weights/ 以下に配置
mkdir -p ~/weights/prism-ml/Bonsai-8B-gguf
# Bonsai-8B.gguf をダウンロードして配置
```

### 2. Docker Compose で起動

```bash
docker compose up -d
```

デフォルトでは `~/weights` をモデルディレクトリとしてマウントします。  
別のパスを使う場合は環境変数で指定してください:

```bash
WEIGHTS_DIR=/path/to/weights docker compose up -d
```

### 3. Docker CLI で起動

```bash
docker build -t llama-server-bonsai .

docker run --gpus all -d \
  -v ~/weights:/workspace/weights:ro \
  -p 8080:8080 \
  llama-server-bonsai
```

### 4. API を使う

```bash
curl http://localhost:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "bonsai",
    "messages": [{"role": "user", "content": "Hello!"}]
  }'
```

## Configuration

コンテナ起動時に引数を上書きすることで設定を変更できます。

```bash
docker run --gpus all \
  -v ~/weights:/workspace/weights:ro \
  -p 8080:8080 \
  llama-server-bonsai \
  -m /workspace/weights/prism-ml/Bonsai-8B-gguf/Bonsai-8B.gguf \
  --host 0.0.0.0 \
  --port 8080 \
  -ngl 99 \
  -c 4096
```

主なオプション:

| Option | Description | Default |
|--------|-------------|---------|
| `-m` | モデルファイルのパス | `/workspace/weights/prism-ml/Bonsai-8B-gguf/Bonsai-8B.gguf` |
| `-ngl` | GPU にオフロードするレイヤー数 | `99` |
| `-c` | コンテキスト長 | llama.cpp デフォルト |
| `--port` | API ポート | `8080` |

## Build Options

ビルド時に引数をカスタマイズできます。

```bash
docker build \
  --build-arg BASE_IMAGE=nvidia/cuda:13.0.0-devel-ubuntu24.04 \
  --build-arg LLAMA_CPP_REF=prism \
  -t llama-server-bonsai .
```

| Build Arg | Description | Default |
|-----------|-------------|---------|
| `BASE_IMAGE` | ビルドステージのベースイメージ | `nvidia/cuda:13.0.0-devel-ubuntu24.04` |
| `LLAMA_CPP_REF` | PrismML llama.cpp のブランチ/タグ | `prism` |

## License

[MIT](LICENSE)
