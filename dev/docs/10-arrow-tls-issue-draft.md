# issue draft: bundled libarrow TLS crash on first parquet open

> Draft GitHub issue body for `jimbrig/gdalraster.windows`. Prepared from the
> SpatialLake debugging session (2026-08-07). Companion doc:
> `09-arrow-tls-handoff.md`. Local evidence harness:
> `C:\Users\jimmy\AppData\Local\Temp\arf-repro\` (keep stable until this lands).

---

Suggested title:

**bug: access violation in bundled libarrow.dll on first parquet open when other TLS-heavy native packages are loaded (MinGW emutls)**

Suggested labels: `bug`, `runtime`, `arrow`, `upstream-analysis`

---

## Summary

R sessions using the bundle crash hard (exit code `-1073741819` / `0xC0000005`,
no R-level error, no traceback possible) on the **first** GDAL parquet dataset
open, but only when certain other native packages are already loaded in the
process. The fault is a thread-local storage (TLS) lookup inside the bundled
`libarrow.dll` returning a null/garbage per-thread block — a MinGW emulated-TLS
failure mode, not a GDAL or gdalraster code bug, and not reproducible on
Linux/ELF TLS.

This is the failure class predicted in `08-windows-dll-abi-deep-dive.md`:
many MinGW modules each owning TLS/runtime state, mapped into an R process
that already has its own native DLL population.

## Environment

- Windows 11 (win32 10.0.29639), R 4.6.1 ucrt, Rtools45
- bundle release `gdal-v3.13.1` (GDAL 3.13.1, GEOS 3.13.0, PROJ 9.8.0)
- `gdalraster` built from source against the bundle per the package flow
- bundle installed with the shared closure (~165 DLLs incl. `libarrow.dll`
  12 MB, `libparquet.dll`, thrift/absl/aws-sdk subtree)

## Symptom

```r
# works in a "quiet" process:
gdalraster::ogr_ds_layer_names("big.parquet")   # ok

# same call, same session type, after loading a Rust-cdylib package
# (freestiler) plus httpuv/later, on top of sf/terra/vapour imports:
gdalraster::ogr_ds_layer_names("big.parquet")   # process dies, 0xC0000005
```

The terminal reports:

```
The terminal process "...Rterm.exe '--no-save', '--no-restore'" terminated with exit code: -1073741819.
```

## Reproduction matrix

All runs: `Rterm.exe --ess --vanilla` (no profile, no IDE, no extensions),
piping the statements as top-level REPL input. Deterministic across reruns.

| Loaded before first parquet open | Result |
|---|---|
| gdalraster + sf + terra + vapour + geos (one package's import stack) | ok |
| + freestiler (Rust cdylib) only | ok |
| + httpuv/later only | ok |
| + freestiler + httpuv | **crash** |
| + data.table + igraph (control: plain C DLLs) | ok |
| freestiler + httpuv loaded FIRST, then bare gdalraster only | ok |
| any crashing combination, but one parquet open performed earlier | ok |

Key properties:

1. **first-open immunity** — one successful parquet open makes the process
   permanently immune, regardless of what loads afterwards. The failure window
   is libarrow's lazy first-use TLS initialization.
2. **order-independent within the window** — swapping which package loads
   first still crashes; what matters is the TLS-consuming module population at
   the moment of Arrow's first use.
3. **host-process dependent** — the identical loaded-namespace set survives
   under a Rust host binary (`arf.exe`) and dies under `Rterm.exe`, consistent
   with per-process TLS slot budget/layout rather than a code path bug.
4. **not module count alone** — two extra plain-C DLLs were harmless; the
   Rust std runtime + httpuv/later combination tipped it.
5. **not an IDE/extension bug** — the vscode-R session watcher only correlated
   because `r.session.useWebServer: true` loads `httpuv`/`later` into every
   extension terminal before user code runs, reliably entering the window.

## Debugger evidence

Win32 debug-API harness (`dbg.py` in the local repro folder) launching the
crashing scenario:

```
ACCESS VIOLATION first_chance=1
  on thread #main/0 (tid 7820), total threads created so far: 5
  read of 0x18
  faulting IP: 0x7ffc983020bf in libarrow.dll+0x6320bf
  (...\gdalraster\libs\x64\libarrow.dll)
total modules loaded: 284, total threads created: 5
```

Disassembly at the fault (objdump, image base 0x334de0000):

```asm
3354120a0: mov 0x3bfa29(%rip),%rax   # load TLS index/key
3354120a7: lea 0x55b952(%rip),%rdx   # TLS variable descriptor
3354120ae: shl $0x3,%rax
3354120b2: mov %gs:(%eax),%rax       # TEB-relative TLS slot read
3354120b7: test %rax,%rax
3354120ba: je   3354120c3
3354120bc: mov (%rax),%rax           # deref per-thread block
3354120bf: mov 0x18(%rax),%rdx       # <-- FAULT: block ptr is null
```

i.e. the inlined TlsGetValue-style fast path of a `__thread`/emutls variable:
the slot is non-null but the per-thread data it points at is not valid for the
main thread. `libarrow.dll` is stripped (no DWARF), nearest export is ~52 KB
away, so no symbol name — but the shape is unambiguous.

Every DLL in the bundle carries a TLS directory (174/174 scanned; largest
static TLS blocks: libSFCGAL 65 KB, libopenblas 60 KB). The likely TLS-owning
object inside Arrow is its bundled allocator (mimalloc/jemalloc), both known
heavy TLS users on Windows.

## Root cause (working model)

GCC/MinGW builds use emulated TLS with lazily allocated per-thread slots.
libarrow initializes its emutls object on **first use** (first parquet open),
not at DLL load. If enough other dynamic TLS consumers (Rust std runtime,
later/httpuv, etc.) registered between process start and that first use, the
lookup's fast path resolves to an invalid block and dereferences garbage.
Whether a given session crashes depends on the host binary and the exact
package population — which is why it presents as flaky, environment-specific,
and IDE-correlated.

## Proposed fixes

### A. near-term (runtime layer, no CI change)

Warm the parquet driver as early as possible in every session:

- ship a ~1 KB parquet in `inst/extdata`
- in `activate_gdal_runtime()` / the managed `.Rprofile` hook, immediately
  after the existing `dyn.load()` preload of `libgdal-*.dll`, perform one
  `gdalraster::ogr_ds_layer_count()` on it (guarded, silent on failure)

Empirically validated end-to-end: with the warm-up as the first statement,
the previously always-crashing worst case (user profile + vscode-R session
watcher + five `pkgload::load_all()` + sf/terra stacks + 100M-row parquet
open) exits 0.

Caveat: warm-up placed in a consumer package's `.onLoad` (tested in
gdalvector) is insufficient — its own sf/terra/vapour imports load first and
can already close the window. Placement must be profile/activation-time.

### B. real fix (CI build change, preserves the bundle architecture)

Fold the Arrow subtree into `libgdal-*.dll`; keep PROJ/GEOS/SQLite/HDF5/etc.
shared exactly as today:

1. new CI step before `tools/build_gdal.sh`: build Apache Arrow from source
   (MinGW/UCRT64, same toolchain) with `ARROW_BUILD_STATIC=ON`,
   `ARROW_BUILD_SHARED=OFF`, `ARROW_PARQUET=ON`, `ARROW_MIMALLOC=OFF`,
   `ARROW_JEMALLOC=OFF` (system allocator removes the prime TLS suspect)
2. point GDAL cmake at that prefix (keep `GDAL_USE_ARROW=ON`,
   `GDAL_USE_PARQUET=ON`)
3. extend `collect_dlls.sh` banned-DLL check: `libarrow*.dll`,
   `libparquet*.dll`, `libthrift*.dll` must NOT appear in the bundle
4. regression gate: e2e job that loads a TLS-noisy process (httpuv + a Rust
   cdylib package) and then performs the first parquet open

Rationale: MSYS2 ships Arrow shared-only (no `libarrow.a`), so the current
forest is inherited from packaging, not chosen; the crash faulted inside
libarrow specifically; folding it moves Arrow's TLS to `libgdal` load time,
which `activate_gdal_runtime()` already makes eager. Same genre as the
PDF/podofo disable: remove the hostile DLL from the import graph.

Risks: Arrow-from-source on GHA MinGW is a real build cost; must remain
ABI-compatible with Rtools-built gdalraster (MSVC-built Arrow is rejected);
llvm-mingw native-TLS is a separate larger experiment (C++ ABI drift risk).

### C. explicitly out of scope

- CRAN-style static GDAL vendored into `gdalraster.dll` (deletes the product:
  shared modern libgdal + Algorithm API + parquet + osgeo_utils)
- full MXE-style single mega-DLL
- changes to the R extension / IDE side (exonerated by the `--vanilla` repro)

## Open questions

1. warm-up without gdalraster installed: R cannot safely call `GDALOpenEx`
   on the preloaded DLL via `.Call` (SEXP signature mismatch), so activation-
   time warm-up realistically requires gdalraster to be installed, or a tiny
   compiled shim shipped with the package. Current recommendation: guard the
   warm-up on `requireNamespace("gdalraster", quietly = TRUE)`.
2. minimal Arrow cmake feature set for GDAL's parquet driver (parquet +
   dataset confirmed needed; acero/compute/S3 to be determined during the CI
   prototype — the bundled `libarrow_acero`/`libarrow_dataset`/
   `libarrow_compute` DLLs suggest dataset+acero are in the current link).
3. regression test shape: e2e workflow job vs package unit test with
   Suggests. e2e job preferred — the failure is process-population-dependent
   and needs a controlled fresh process.

## Evidence artifacts (local, maintainer machine)

`C:\Users\jimmy\AppData\Local\Temp\arf-repro\`:

| file | purpose |
|---|---|
| `repro_p2.R` | minimal deterministic crash (gdalvector + artifactviewer) |
| `repro_pair.R` / `repro_min2.R` | package-pair bisection scripts |
| `repro_warm.R` / `repro_fix.R` | warm-up passes (tiny-parquet variant) |
| `repro_input2.R` | full worst-case scenario passing with first-line warm-up |
| `dbg.py` | Win32 debug-API harness: faulting module + thread + disasm addr |
| `out_*.txt` | run logs for every matrix row |

Session narrative: `C:\Users\jimmy\Downloads\cursor_r_session_crash.md`;
SpatialLake-side summary: `G:\SpatialLake\docs\temp\gdalraster.windows.debugging.md`.
