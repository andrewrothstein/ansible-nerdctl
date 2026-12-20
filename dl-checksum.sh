#!/usr/bin/env bash
set -e
readonly MIRROR=https://github.com/containerd/nerdctl/releases/download
DIR=$(mktemp -d)
readonly DIR
trap 'rm -rf "$DIR"' EXIT

# https://github.com/containerd/nerdctl/releases/download/v0.20.0/SHA256SUMS
# https://github.com/containerd/nerdctl/releases/download/v0.20.0/nerdctl-0.20.0-linux-amd64.tar.gz

dl()
{
    local lchecksum=$1
    local ver=$2
    local os=$3
    local arch=$4
    local archive_type=${5:-"tar.gz"}
    local platform="${os}-${arch}"
    local file="nerdctl-${ver}-${platform}.${archive_type}"
    local url="$MIRROR/v${ver}/$file"
    local sum
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksum")
    if [[ ! "$sum" =~ ^[0-9a-f]{64}$ ]]; then
        echo "ERROR: no valid sha256 for $file in SHA256SUMS of $ver" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

# like dl, but skip platforms that this release does not publish
# (e.g. linux-loong64 starts at 2.1.1)
dl_opt()
{
    local lchecksum=$1
    local ver=$2
    local os=$3
    local arch=$4
    local archive_type=${5:-"tar.gz"}
    local file="nerdctl-${ver}-${os}-${arch}.${archive_type}"
    if awk -v f="$file" '$2 == f || $2 == "*" f {found=1} END {exit !found}' "$lchecksum"; then
        dl "$@"
    fi
}

dl_ver () {
    local ver=$1
    local checksum_url="${MIRROR}/v${ver}/SHA256SUMS"
    local lchecksum="$DIR/nerdctl_${ver}_SHA256SUMS.txt"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksum" "$checksum_url"

    printf "  # %s\n" "$checksum_url"
    printf "  '%s':\n" "$ver"
    dl "$lchecksum" "$ver" freebsd amd64
    dl "$lchecksum" "$ver" linux amd64
    dl "$lchecksum" "$ver" linux arm-v7
    dl "$lchecksum" "$ver" linux arm64
    dl_opt "$lchecksum" "$ver" linux loong64
    dl "$lchecksum" "$ver" linux ppc64le
    dl "$lchecksum" "$ver" linux riscv64
    dl "$lchecksum" "$ver" linux s390x
    dl "$lchecksum" "$ver" windows amd64
}

for v in "${@:-2.4.4}"; do
    dl_ver "$v"
done
