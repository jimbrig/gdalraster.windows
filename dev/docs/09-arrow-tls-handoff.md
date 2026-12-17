# handoff: SpatialLake crash ↔ gdalraster.windows

> Cross-agent bridge. Non-normative. Written 2026-08-07 so the SpatialLake
> debugger session and this package's design constraints share one page.
>
> SpatialLake export: `C:\Users\jimmy\Downloads\cursor_r_session_crash.md`
> Repro harness: `C:\Users\jimmy\AppData\Local\Temp\arf-repro\`
> User summary: `G:\SpatialLake\docs\temp\gdalraster.windows.debugging.md`

## consensus (both agents agree)

1. **Not an R-extension bug.** Crash reproduces in bare `Rterm.exe --vanilla`
   (exit `0xC0000005`). Extension attach only makes it *reliable* because it
   loads `httpuv`/`later` early.
2. **Fault site:** `libarrow.dll` TLS lookup on first parquet open
   (`libarrow.dll+0x6320bf` in the SpatialLake `dbg.py` run). Windows +
   MinGW emulated TLS, not Linux ELF TLS.
3. **Trigger:** process already populated with other TLS-heavy native modules
   (`freestiler` + `httpuv`, on top of `sf`/`terra`/`vapour`) *before* Arrow's
   first use. Order-dependent. Not "two libarrows fighting" — only the
   bundle's libarrow was present.
4. **Proven mitigation:** open any parquet through GDAL *before* those other
   packages load. Once Arrow TLS is initialized, later opens are safe.
5. **DLL forest is intentional** in this repo: shared `libgdal-*.dll` + MSYS2
   shared deps + `collect_dlls.sh` closure. Only GCC runtime is static today
   (`-static-libgcc/-static-libstdc++` + winpthread). See `tools/build_gdal.sh`,
   `dev/docs/00-the-full-picture.md`, `08-windows-dll-abi-deep-dive.md`.

## constraints SpatialLake must not violate

gdalraster.windows exists because stock Rtools/CRAN GDAL:

- lacks a usable parquet / modern Algorithm API story for this project
- historically left `gdal_global_reg_names()` empty under some static/MXE paths

So **do not** propose "ship like CRAN sf/terra" (static GDAL *into*
`gdalraster.dll`, abandon the shared runtime bundle). That deletes the product.

Must keep:

- shared, versioned `libgdal-*.dll` runtime install under `R_user_dir`
- muparser + Algorithm API registry non-empty
- Arrow/Parquet driver available to GDAL
- pure-python `osgeo_utils` for embedded-python algorithms
- MinGW/UCRT ABI compatible with Rtools source builds of `gdalraster`
- non-destructive installs; CI builds the bundle, package code builds gdalraster

## what gdalraster.windows should do (ordered)

### A. Near-term mitigation (this package's runtime layer)

Ship a tiny parquet in `inst/extdata` and warm the parquet driver inside
`activate_gdal_runtime()` / the `.Rprofile` hook **immediately after**
`libgdal` preload, as early as possible in every session.

Caveat: a true GDAL open needs either `gdalraster` already loadable, or a
tiny helper that calls `GDALOpenEx` against the preloaded DLL. Profile-level
warm-up before other packages is the empirically validated shape
(SpatialLake final extension+profile run passed with first-statement warm-up).

Do **not** rely only on a consumer package's `.onLoad` (e.g. gdalvector
`zzz.R`): imports of `sf`/`terra`/`vapour` can already consume TLS slots
before the warm-up runs.

### B. Targeted build fix (preserves architecture)

**Statically fold Arrow/Parquet (+ Thrift/absl as required) into
`libgdal-*.dll`**, leave PROJ/GEOS/HDF5/etc. shared as today.

Why this is the right lever:

- MSYS2 ships Arrow shared-only (no `libarrow.a`) → current forest is inherited
- crash faulted inside `libarrow.dll`, not GEOS/PROJ
- fewer TLS-owning modules in the hostile subtree; Arrow TLS init moves to
  `libgdal` load time (already eager via `activate_gdal_runtime()`)
- same genre of fix as disabling PDF/podofo: remove the hostile DLL from the
  import graph rather than hoping the host process is quiet

CI shape (sketch, not yet implemented):

1. Before `tools/build_gdal.sh`, build Apache Arrow from source with
   `ARROW_BUILD_STATIC=ON`, `ARROW_BUILD_SHARED=OFF`, `ARROW_PARQUET=ON`,
   and almost certainly `ARROW_MIMALLOC=OFF` / `ARROW_JEMALLOC=OFF`
   (allocator TLS is a prime suspect for the faulting lookup).
2. Point GDAL cmake at that prefix (`GDAL_USE_ARROW=ON` etc.).
3. Extend `collect_dlls.sh` banned-DLL / closure checks so `libarrow*.dll` /
   `libparquet*.dll` must **not** appear in the published bundle.
4. Keep LoadLibrary smoke gate + e2e parquet open with a noisy process
   (httpuv-like) as a regression test.

Risks to price in before coding:

- Arrow-from-source on MinGW/UCRT in GHA is non-trivial (build time, deps)
- must stay ABI-compatible with Rtools-built `gdalraster`
- **reject** MSVC-built Arrow (cannot link into MinGW `libgdal`)
- **treat llvm-mingw native-TLS** as a separate, larger experiment — it can
  help TLS but risks C++ ABI drift vs Rtools GCC for the gdalraster bind

### C. Out of scope / reject

- Fully static MXE-style stack into one mega-DLL (unless forced later)
- Vendoring the whole runtime into `gdalraster.dll` like CRAN
- Blaming / rewriting the R extension
- Assuming Linux parity for this failure mode

## message for the SpatialLake agent

Paste or `@` this file. Summary of what gdalraster.windows accepts:

> Diagnosis accepted: Windows MinGW emutls / libarrow first-open crash,
> order-dependent, warm-up proven. Architecture constraint: keep shared
> modern `libgdal` runtime + Algorithm API + parquet + osgeo_utils — do not
> CRAN-static the package. Preferred package fix: (1) eager parquet warm-up
> in `activate_gdal_runtime()` / Rprofile hook; (2) CI builds static Arrow
> into `libgdal`, drops shared libarrow from the bundle, preferably with
> mimalloc/jemalloc off. Please keep `arf-repro/` stable and, if useful,
> draft the GitHub issue body from the repro matrix + `dbg.py` evidence;
> implementation lands in `jimbrig/gdalraster.windows`.

## open questions for either agent

1. Can warm-up run against preloaded `libgdal` without `library(gdalraster)`
   (tiny `.Call` / external helper), or must it require gdalraster installed?
2. Minimal Arrow cmake feature set GDAL's parquet driver actually needs
   (parquet + dataset? acero? S3?)?
3. Should e2e grow a "load httpuv + freestiler, then open parquet" job, or a
   package unit test with those Suggests?
