#!/usr/bin/env bash
set -euo pipefail

row() {
  local version="" bundle=${path%%.artifactbundle/*}.artifactbundle/sbom.spdx.json
  if [[ $1 == swift* ]]; then
    version=$(cat .swift-version)
  elif [ -f "$bundle" ]; then
    version=$(jq -r --arg name "${3:-$1}" 'first(.packages[] | select(.name == $name) | .versionInfo) // ""' "$bundle")
  elif command -v dpkg-query > /dev/null; then
    version=$(dpkg-query --search "$path" 2> /dev/null | head -n 1 | cut -d : -f 1 | xargs -r dpkg-query --show --showformat "\${Version}" || true)
  fi
  printf '%s\t%s\t%s\t-\t\n' "$1" "${version:--}" "$2"
}

{
  status=0
  while IFS= read -r path; do
    if [ -e "$path" ]; then
      path=$(cd "$(dirname "$path")" && pwd -P)/${path##*/}
    fi
    case "${path##*/}" in
      libc++*.a | libunwind.a | libclang_rt.* | clang_rt.*) row llvm "Apache-2.0 WITH LLVM-exception" ;;
      libgcc*.a | crtbegin*.o | crtend*.o | libstdc++*.a | libatomic.a) row gcc "GPL-3.0-or-later WITH GCC-exception-3.1" ;;
      lib_FoundationICU.a) row swift-foundation-icu "Apache-2.0 WITH Swift-exception AND Unicode-3.0" ;;
      lib*Foundation*.a | lib_CF*Interface.a) row swift-foundation "Apache-2.0 WITH Swift-exception" ;;
      libswift*.a | swiftrt.o | libdispatch.a | libBlocksRuntime.a) row swift "Apache-2.0 WITH Swift-exception" ;;
      libfts.a) row musl-fts BSD-3-Clause ;;
      libmimalloc.a) row mimalloc MIT ;;
      libcurl.a) row curl curl ;;
      libssl.a | libcrypto.a) row boringssl "OpenSSL AND ISC AND MIT" ;;
      libz.a) row zlib Zlib ;;
      libbz2.a) row bzip2 bzip2-1.0.6 ;;
      liblzma.a) row xz 0BSD "XZ Utils" ;;
      libarchive.a) row libarchive BSD-2-Clause ;;
      libxml2.a) row libxml2 MIT ;;
      libc.a | libc_nonshared.a | libm.a | libpthread.a | libdl.a | librt.a | libresolv.a | libutil.a | libcrypt.a | libxnet.a | *crt1.o | crti.o | crtn.o)
        case "$path" in
          */musl-*)
            row musl MIT
            row mimalloc MIT
            ;;
          *) row glibc "LGPL-2.1-or-later WITH link-exception" ;;
        esac
        ;;
      *.a)
        library=$(basename "$path" .a)
        if [ -f ".github/notices/$library.txt" ]; then
          row "$library" "license below"
        elif [[ $path == *.artifactbundle/* || $path != "$(pwd -P)"/* ]]; then
          echo "$path is part of the program. Read its license and put the text in .github/notices/$library.txt" >&2
          status=1
        fi
        ;;
    esac
  done < <(cat /dev/null "$@" | LC_ALL=C grep -aoE '(^| )/[^():[]*\.(a|o)([[(:]|$)' | sed 's/^ //; s/[[(:]$//' | sort -u)
  exit "$status"
} | sort -u
