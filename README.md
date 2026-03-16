# sample-golang-hummingbird

A sample Go HTTP application built on [Red Hat Hummingbird](https://www.redhat.com/en/topics/linux/what-is-hummingbird) container images. This project serves as the Go test case for **Module 2.2 (Custom Build Strategies)** in the Zero-CVE Hummingbird Workshop.

It demonstrates that Hummingbird images can run statically compiled Go binaries while maintaining a **zero-CVE posture** at the OS layer.

## Architecture

### Request Flow

```mermaid
flowchart LR
    Client -->|HTTP| Server[":8080"]
    Server --> RootHandler["GET /"]
    Server --> HealthHandler["GET /health"]
    Server --> ComputeHandler["POST /compute"]
    Server --> SampleHandler["GET /compute/sample"]
    RootHandler --> RuntimeInfo["Go version, OS, Arch, CPUs"]
    HealthHandler --> HealthJSON["{status: healthy}"]
    ComputeHandler --> Fibonacci["Iterative fib(n)"]
    SampleHandler --> FibSample["fib(20) = 6765"]
```

### Container Build Pipeline

```mermaid
flowchart TB
    subgraph builder ["Stage 1: Builder (UBI9 Go Toolset)"]
        CopyMod["COPY go.mod go.sum"] --> Download["go mod download"]
        Download --> CopySrc["COPY source"]
        CopySrc --> Compile["CGO_ENABLED=0 go build -o app"]
    end
    subgraph runtime ["Stage 2: Runtime (Hummingbird core-runtime)"]
        CopyBin["COPY --from=builder app"] --> SetUser["USER 65532"]
        SetUser --> Expose["EXPOSE 8080"]
        Expose --> Entrypoint["ENTRYPOINT ./app"]
    end
    builder --> runtime
```

### CI/CD Pipeline

```mermaid
flowchart LR
    Push["Push / PR"] --> Build["Build Job"]
    Build -->|go vet, test, build| Container["Container Job"]
    Container -->|docker build| Security["Security Job"]
    Security --> Grype["Grype Scan"]
    Security --> SBOM["Syft SBOM"]
    Grype -->|"Fail on High/Critical"| Result["Pass / Fail"]
```

## API Endpoints

| Method | Path              | Description                                  |
|--------|-------------------|----------------------------------------------|
| GET    | `/`               | Runtime info (Go version, OS, arch, CPUs)    |
| GET    | `/health`         | Health check                                 |
| POST   | `/compute`        | Fibonacci computation for a given `n`        |
| GET    | `/compute/sample` | Fibonacci of 20 (quick demo)                 |

### Example Requests

```bash
# Runtime info
curl http://localhost:8080/

# Health check
curl http://localhost:8080/health

# Compute fibonacci of 10
curl -X POST http://localhost:8080/compute \
  -H "Content-Type: application/json" \
  -d '{"n": 10}'

# Sample computation (n=20)
curl http://localhost:8080/compute/sample
```

### Example Responses

**GET /**
```json
{
  "goVersion": "go1.22.0",
  "os": "linux",
  "arch": "amd64",
  "numCPUs": 4
}
```

**GET /health**
```json
{
  "status": "healthy"
}
```

**POST /compute** (with `{"n": 10}`)
```json
{
  "input": 10,
  "result": 55,
  "algorithm": "iterative"
}
```

## Local Development

### Prerequisites

- Go 1.22+

### Run Locally

```bash
go run main.go
```

The server starts on port **8080**.

### Build Binary

```bash
CGO_ENABLED=0 go build -o app .
./app
```

## Container Build

### With Podman

```bash
podman build -f Containerfile -t sample-golang-hummingbird .
podman run -p 8080:8080 sample-golang-hummingbird
```

### With Docker

```bash
docker build -f Containerfile -t sample-golang-hummingbird .
docker run -p 8080:8080 sample-golang-hummingbird
```

## Container Details

| Property       | Value                                                |
|----------------|------------------------------------------------------|
| Builder image  | `registry.access.redhat.com/ubi9/go-toolset:latest`  |
| Runtime image  | `quay.io/hummingbird-hatchling/core-runtime:2`       |
| Binary         | Statically linked (`CGO_ENABLED=0`)                  |
| Container user | 65532 (non-root)                                     |
| Port           | 8080                                                 |

## License

See [LICENSE](LICENSE) for details.
