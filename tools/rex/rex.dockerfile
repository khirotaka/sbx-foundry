# syntax=docker/dockerfile:1
# Rex（マルチプレクサ）のサーバー兼 CLI を、公式のリリース tarball から /usr/local/bin/rex に置くだけの overlay。
# `install.sh --tarball` と同じ取得先・同じ検証（release API が公開する sha256）。
# deb パッケージは rex ユーザーの作成や systemd unit、PAM 設定を伴い、overlay で運べないので tarball にする。
FROM debian:trixie-slim AS build
ARG TARGETARCH
ARG REX_VERSION
ARG REX_COMMIT
ARG REX_SHA256_AMD64
ARG REX_SHA256_ARM64

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    case "$TARGETARCH" in \
      amd64) sum=$REX_SHA256_AMD64 ;; \
      arm64) sum=$REX_SHA256_ARM64 ;; \
      *) echo "unsupported arch: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    file="rex-linux-${TARGETARCH}.tar.gz"; \
    curl -fsSL -o /tmp/rex.tgz \
      "https://blob.superlogical.com/download/rex/stable/${REX_COMMIT}/${file}"; \
    echo "$sum  /tmp/rex.tgz" | sha256sum -c -; \
    mkdir -p /tmp/unpack /out/usr/local/bin; \
    tar -xzf /tmp/rex.tgz -C /tmp/unpack --no-same-owner; \
    install -m 0755 -o 0 -g 0 /tmp/unpack/rex /out/usr/local/bin/rex

# 固定した版が本当に入っているかを確かめる（provides の版はここで担保する）。
RUN set -eux; \
    /out/usr/local/bin/rex version 2>&1 | tee /tmp/v; \
    grep -q "^rex ${REX_VERSION}\$" /tmp/v

FROM scratch
COPY --from=build /out /
