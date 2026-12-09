#!/usr/bin/env bash
# =============================================================================
# build_arrow.sh — Build static Apache Arrow for the GDAL Windows bundle
#
# Arrow is built with the MSYS2 UCRT64/MinGW toolchain used for GDAL and
# installed to a dedicated prefix. GDAL then folds these static libraries into
# libgdal-*.dll. Shared Arrow/Parquet/Thrift DLLs are intentionally excluded:
# the previous shared libarrow.dll crashed during lazy MinGW emulated-TLS
# initialization when loaded into TLS-heavy R processes.
#
# Environment variables (set by the GitHub Actions workflow):
#   ARROW_VER         : Apache Arrow release version, e.g. "25.0.0"
#   ARROW_INSTALL_DIR : cmake install prefix consumed by build_gdal.sh
# =============================================================================
set -euo pipefail

: "${ARROW_VER:?ARROW_VER must be set}"
: "${ARROW_INSTALL_DIR:?ARROW_INSTALL_DIR must be set}"

ARROW_INSTALL_DIR="$(cygpath -u "${ARROW_INSTALL_DIR}")"

echo "============================================"
echo "  Building static Apache Arrow ${ARROW_VER}"
echo "  Install prefix: ${ARROW_INSTALL_DIR}"
echo "============================================"

SRC_DIR="/tmp/arrow-src"
ARROW_TAG="apache-arrow-${ARROW_VER}"

if [[ -d "${SRC_DIR}/.git" ]]; then
    echo ">>> Reusing existing clone at ${SRC_DIR}"
    git -C "${SRC_DIR}" fetch --depth=1 origin \
        "refs/tags/${ARROW_TAG}:refs/tags/${ARROW_TAG}" 2>/dev/null || true
    git -C "${SRC_DIR}" checkout "${ARROW_TAG}"
else
    echo ">>> Cloning Apache Arrow ${ARROW_VER} (shallow)"
    git clone \
        --depth=1 \
        --branch="${ARROW_TAG}" \
        https://github.com/apache/arrow.git \
        "${SRC_DIR}"
fi

rm -rf "${SRC_DIR}/cpp/build" "${ARROW_INSTALL_DIR}"

# MSYS2 now ships CMake >= 4.5, which rejects Boost.Locale's source_group(TREE)
# call for include/boost/locale.hpp (sibling of include/boost/locale/). Arrow
# 25/26 still pin Boost releases without boostorg/locale#273, so backport the
# same patch Arrow applied in apache/arrow#55749 before configuring.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOOST_LOCALE_PATCH="${SCRIPT_DIR}/patches/boost-locale-source-group.patch"
ARROW_TOOLCHAIN_PATCH="${SCRIPT_DIR}/patches/arrow-boost-locale-cmake45.patch"
if [[ ! -f "${BOOST_LOCALE_PATCH}" ]]; then
    echo "FATAL: missing Boost.Locale CMake 4.5 patch: ${BOOST_LOCALE_PATCH}"
    exit 1
fi
if [[ ! -f "${ARROW_TOOLCHAIN_PATCH}" ]]; then
    echo "FATAL: missing Arrow toolchain patch: ${ARROW_TOOLCHAIN_PATCH}"
    exit 1
fi
if ! command -v patch >/dev/null 2>&1; then
    echo "FATAL: patch(1) is required to apply the Boost.Locale CMake 4.5 fix"
    exit 1
fi

cp "${BOOST_LOCALE_PATCH}" \
    "${SRC_DIR}/cpp/cmake_modules/boost-locale-source-group.patch"
if grep -q 'boost-locale-source-group.patch' \
    "${SRC_DIR}/cpp/cmake_modules/ThirdpartyToolchain.cmake"; then
    echo ">>> Arrow ThirdpartyToolchain already wires Boost.Locale patch"
else
    echo ">>> Patching Arrow ThirdpartyToolchain for Boost.Locale / CMake 4.5"
    patch -d "${SRC_DIR}" -p1 < "${ARROW_TOOLCHAIN_PATCH}"
fi

# Arrow's bundled dependency mode produces libarrow_bundled_dependencies.a for
# Thrift/snappy/brotli/etc. zlib stays a MSYS2 static archive (avoids Arrow's
# MinGW bundled-zlib naming bug). lz4/zstd use the same MSYS2 *shared* import
# libraries GDAL already links — mixing Arrow-static + GDAL-shared copies of
# those codecs fails the final libgdal link with multiple-definition errors.
# The system allocator avoids the mimalloc/jemalloc TLS state implicated by
# the original first-Parquet-open crash.
if [[ ! -f /ucrt64/lib/libz.a ]]; then
    echo "FATAL: required static zlib archive missing: /ucrt64/lib/libz.a"
    exit 1
fi
for codec_lib in /ucrt64/lib/liblz4.dll.a /ucrt64/lib/libzstd.dll.a; do
    if [[ ! -f "${codec_lib}" ]]; then
        echo "FATAL: required shared codec import library missing: ${codec_lib}"
        exit 1
    fi
done

echo ""
echo ">>> cmake configure"
cmake -S "${SRC_DIR}/cpp" -B "${SRC_DIR}/cpp/build" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${ARROW_INSTALL_DIR}" \
    -DCMAKE_C_FLAGS_RELEASE="-O2 -DNDEBUG" \
    -DCMAKE_CXX_FLAGS_RELEASE="-O2 -DNDEBUG" \
    -DBUILD_SHARED_LIBS=OFF \
    \
    -DARROW_BUILD_STATIC=ON \
    -DARROW_BUILD_SHARED=OFF \
    -DARROW_DEPENDENCY_SOURCE=BUNDLED \
    -DARROW_DEPENDENCY_USE_SHARED=OFF \
    -DARROW_THRIFT_USE_SHARED=OFF \
    -DZLIB_SOURCE=SYSTEM \
    -DZLIB_USE_STATIC_LIBS=ON \
    -DZLIB_LIBRARY=/ucrt64/lib/libz.a \
    -DZLIB_INCLUDE_DIR=/ucrt64/include \
    -Dlz4_SOURCE=SYSTEM \
    -DLZ4_USE_STATIC_LIBS=OFF \
    -DLZ4_LIBRARY=/ucrt64/lib/liblz4.dll.a \
    -DLZ4_INCLUDE_DIR=/ucrt64/include \
    -Dzstd_SOURCE=SYSTEM \
    -Dzstd_USE_STATIC_LIBS=OFF \
    -Dzstd_LIBRARY=/ucrt64/lib/libzstd.dll.a \
    -Dzstd_INCLUDE_DIR=/ucrt64/include \
    \
    -DARROW_PARQUET=ON \
    -DARROW_DATASET=ON \
    -DARROW_ACERO=ON \
    -DARROW_COMPUTE=ON \
    -DARROW_FILESYSTEM=ON \
    \
    -DARROW_MIMALLOC=OFF \
    -DARROW_JEMALLOC=OFF \
    -DARROW_WITH_BROTLI=ON \
    -DARROW_WITH_BZ2=ON \
    -DARROW_WITH_LZ4=ON \
    -DARROW_WITH_SNAPPY=ON \
    -DARROW_WITH_ZLIB=ON \
    -DARROW_WITH_ZSTD=ON \
    \
    -DARROW_BUILD_BENCHMARKS=OFF \
    -DARROW_BUILD_EXAMPLES=OFF \
    -DARROW_BUILD_INTEGRATION=OFF \
    -DARROW_BUILD_TESTS=OFF \
    -DARROW_BUILD_UTILITIES=OFF \
    -DARROW_CSV=OFF \
    -DARROW_FLIGHT=OFF \
    -DARROW_GANDIVA=OFF \
    -DARROW_HDFS=OFF \
    -DARROW_JSON=OFF \
    -DARROW_S3=OFF \
    -DPARQUET_BUILD_EXECUTABLES=OFF \
    -DPARQUET_REQUIRE_ENCRYPTION=OFF

NCPUS=$(nproc)
echo ""
echo ">>> cmake build (${NCPUS} cores)"
cmake --build "${SRC_DIR}/cpp/build" -j"${NCPUS}"

echo ""
echo ">>> cmake install -> ${ARROW_INSTALL_DIR}"
cmake --install "${SRC_DIR}/cpp/build"

required_targets=(
    "Arrow/ArrowConfig.cmake"
    "ArrowDataset/ArrowDatasetConfig.cmake"
    "ArrowCompute/ArrowComputeConfig.cmake"
    "Parquet/ParquetConfig.cmake"
)
for config in "${required_targets[@]}"; do
    if [[ ! -f "${ARROW_INSTALL_DIR}/lib/cmake/${config}" ]]; then
        echo "FATAL: required static Arrow CMake target missing: ${config}"
        exit 1
    fi
done

if ! compgen -G "${ARROW_INSTALL_DIR}/lib/libarrow*.a" >/dev/null; then
    echo "FATAL: no static Arrow libraries were installed"
    exit 1
fi
if ! compgen -G "${ARROW_INSTALL_DIR}/lib/libparquet*.a" >/dev/null; then
    echo "FATAL: no static Parquet libraries were installed"
    exit 1
fi
if [[ ! -f "${ARROW_INSTALL_DIR}/lib/libarrow_bundled_dependencies.a" ]]; then
    echo "FATAL: bundled static Arrow dependencies were not installed"
    exit 1
fi
if compgen -G "${ARROW_INSTALL_DIR}/bin/*.dll" >/dev/null; then
    echo "FATAL: static Arrow prefix unexpectedly contains DLLs:"
    printf '  %s\n' "${ARROW_INSTALL_DIR}"/bin/*.dll
    exit 1
fi

# ArrowTargets must not propagate absolute paths to liblz4.a / libzstd.a into
# the GDAL link; those collide with GDAL's liblz4.dll.a / libzstd.dll.a.
echo ""
echo ">>> Checking Arrow CMake targets do not pin static lz4/zstd archives"
if grep -R --include='*.cmake' -E '/ucrt64/lib/lib(lz4|zstd)\.a' \
    "${ARROW_INSTALL_DIR}/lib/cmake" >/tmp/arrow-static-codec-refs.txt 2>/dev/null; then
    echo "FATAL: Arrow CMake package still references static lz4/zstd archives:"
    cat /tmp/arrow-static-codec-refs.txt
    exit 1
fi

echo ""
echo ">>> Static Arrow build complete."
echo "    Libraries:"
printf '  %s\n' "${ARROW_INSTALL_DIR}"/lib/libarrow*.a
printf '  %s\n' "${ARROW_INSTALL_DIR}"/lib/libparquet*.a
