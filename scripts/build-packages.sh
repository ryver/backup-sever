#!/bin/sh
# Gera os pacotes .deb e .rpm do agente (amd64 e arm64) em dist/, tudo em contêineres (não exige Go nem nfpm no host).
#   scripts/build-packages.sh 0.0.36
set -e
cd "$(dirname "$0")/.."
VERSION="${1:?informe a versão, ex.: 0.0.36}"
mkdir -p dist
docker run --rm -v "$PWD":/src -w /src -e VERSION="$VERSION" golang:1.26-alpine sh -c '
  for arch in amd64 arm64; do
    CGO_ENABLED=0 GOOS=linux GOARCH=$arch go build -trimpath \
      -ldflags "-s -w -X github.com/ryver/BritoBackup/internal/version.Version=${VERSION}" \
      -o dist/britobackup-agent-linux-$arch ./cmd/agent
  done
  chown -R '"$(id -u):$(id -g)"' dist'
for arch in amd64 arm64; do
  mkdir -p dist/pkg && cp "dist/britobackup-agent-linux-$arch" dist/pkg/britobackup-agent
  for fmt in deb rpm; do
    docker run --rm -v "$PWD":/src -w /src -u "$(id -u):$(id -g)" -e VERSION="$VERSION" -e ARCH="$arch" \
      goreleaser/nfpm:v2.49.0 package -f packaging/agent/nfpm.yaml -p "$fmt" -t dist/
  done
done
rm -rf dist/pkg
ls -l dist/britobackup-agent*
