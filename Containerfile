ARG BUILDER_IMAGE=registry.access.redhat.com/ubi9/go-toolset:latest
ARG RUNTIME_IMAGE=quay.io/hummingbird-hatchling/core-runtime:2

# Stage 1: Build static binary with UBI Go toolset
FROM ${BUILDER_IMAGE} AS builder

USER 0
ENV GOTOOLCHAIN=auto
WORKDIR /build
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -buildvcs=false -a -installsuffix cgo -o app .

# Stage 2: Runtime on Hummingbird core-runtime
FROM ${RUNTIME_IMAGE}

WORKDIR /app
COPY --from=builder /build/app ./

USER 65532

EXPOSE 8080

ENTRYPOINT ["./app"]
