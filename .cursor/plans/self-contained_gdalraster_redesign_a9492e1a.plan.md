---
name: Self-contained gdalraster redesign
overview: "Rebuild the R package around a self-contained vendored gdalraster (DLLs + data inside the installed package, zero session activation machinery) with a small consistent gdal_* API: setup, sitrep, update, plus plumbing."
todos:
  - id: spike
    content: "Spike: prove vendored-DLL loading (temp package copy + sanitized-PATH subprocess)"
    status: completed
  - id: manifest
    content: Manifest read/write (bundle + built package) and CI zip manifest
    status: pending
  - id: runtime
    content: "gdal_install_runtime(): idempotent, version-aware, keeps move-aside logic"
    status: pending
  - id: build
    content: "gdal_build_gdalraster(): build + vendor DLLs/share/python + stamp"
    status: pending
  - id: porcelain
    content: gdal_setup(), gdal_update(), gdal_sitrep(), gdal_verify() (subprocess), gdal_enable_python(), gdal_uninstall()
    status: pending
  - id: prune
    content: Delete activation/hook/bootstrap machinery and old exports; slim .onAttach
    status: pending
  - id: tests
    content: Rewrite test suite for new units; keep asset + stale-dir tests
    status: pending
  - id: docs
    content: Rewrite vignettes/README/AGENTS.md/NEWS; document new two-call flow
    status: pending
  - id: ci
    content: Update e2e workflow to fresh-session self-containment assertion
    status: pending
isProject: false
---

# Self-Contained gdalraster: API and Architecture Overhaul

## Core architecture change

Today the package activates a runtime *every session* (PATH, env vars, `dyn.load`, `.Rprofile` hooks, `.onLoad` bootstrap). The redesign moves all of that to **install time** by making the built `gdalraster` package self-contained:

```mermaid
flowchart LR
    subgraph buildtime [Install time - gdalraster.windows]
        bundle["GDAL bundle (build-time SDK)<br/>headers, import libs, DLLs, share, python"]
        build["Compile gdalraster<br/>against bundle"]
        vendor["Vendor into installed package:<br/>bin DLLs to libs/x64<br/>share/gdal + share/proj to inst<br/>python to inst"]
        bundle --> build --> vendor
    end
    subgraph runtime [Every future session]
        lib["library(gdalraster)"]
        resolve["R library.dynam DLLpath<br/>resolves whole DLL chain<br/>from libs/x64"]
        data["upstream .onLoad sets<br/>GDAL_DATA / PROJ_LIB<br/>to package dirs"]
        lib --> resolve --> data
    end
    vendor -.->|"self-contained package"| lib
```

Verified enablers:
- `library.dynam()` passes `DLLpath = <pkg>/libs/x64` to `dyn.load()`, which alters the Windows DLL search path for the whole load-time dependency graph — dependent DLLs vendored next to `gdalraster.dll` resolve automatically.
- Upstream `.onLoad` (firelab/gdalraster `R/zzz.R`) already points `GDAL_DATA`/`PROJ_LIB` at package-internal `gdal/`/`proj/` dirs. Upstream `Makevars.win` fills them from `$(R_TOOLS_SOFT)` (Rtools tree) — a version-mismatch bug today; vendoring overwrites them from the bundle.
- The bundle (`gdal_home`) remains installed as a build-time SDK for rebuilds; nothing references it at session time.

**Spike: VALIDATED (2026-07-23, on the maintainer's multi-GDAL machine).** Bundle `bin/*.dll` (161 DLLs, 278 MB) copied into a temp copy of the installed gdalraster; bundle `share/gdal`+`share/proj` replaced the package's `gdal/`/`proj/` dirs. Results from `Rscript --vanilla` subprocesses:

| Scenario | Result |
|----------|--------|
| Vendored copy, sanitized PATH (no gdal-ucrt64/pixi/rtools), no env vars | Loads: GDAL 3.13.1, all 8 registry entries, PROJ 9.8.0, `proj.db` queries work |
| Vendored copy, adversarial PATH with `C:\gdal-ucrt64\bin` (GDAL 3.13.0, identically-named `libgdal-39.dll`) placed first | Still GDAL 3.13.1 — `DLLpath`/`SetDllDirectory` beats `PATH`; immune to other GDAL installs |
| Control: current non-vendored package, sanitized PATH | Fails ("specified module could not be found") — vendoring is the operative mechanism |

Additional finding: `PROJ_LIB` stayed empty in the passing runs — upstream `.onLoad` sets the PROJ search path via the PROJ API (`proj_search_paths()`), only falling back to the env var. `GDAL_DATA` is set package-internally by upstream. Pixi's MSVC GDAL is exe-only on `PATH` and never participates in DLL resolution.

## Isolation on multi-GDAL machines

The design must stay correct with several GDAL installations present (validated above). `gdal_sitrep()` reports, as informational checks: other `libgdal-*.dll` locations on `PATH` (e.g. `C:/gdal-ucrt64/bin`), an already-loaded `libgdal` module in the current session (by-name resolution short-circuits to loaded modules — the one case load order still matters), legacy `.Rprofile` hooks (`getHook(packageEvent("gdalraster", "onLoad"))` non-empty, and the old managed hook block markers in `~/.Rprofile`), and a `gdalraster` in the user library not built by this package. Sitrep suggests cleanup (e.g. remove the legacy hook/PATH entry) but never performs it unprompted.

## Interactive UX

Porcelain functions are interactive-first, script-safe: when `interactive()`, decision points become cli-styled prompts (`utils::askYesNo`/`utils::menu`) — e.g. "runtime gdal-v3.13.0 installed, gdal-v3.13.1 available; update and rebuild?", "replace existing gdalraster in your user library?", "legacy .Rprofile hook detected; remove it?". When non-interactive, prompts are never shown: defaults apply and destructive choices require explicit arguments (`update = TRUE`, `force = TRUE`, `user_lib = TRUE`), keeping CI/e2e deterministic. `gdal_setup()` prints a step plan (cli bullets) before acting and a summary of what changed after.

## New exported API (old names removed, no aliases)

Porcelain:
- `gdal_setup(lib = ..., user_lib = FALSE, update = FALSE)` — idempotent one-shot: check state, install/refresh bundle, build + vendor gdalraster, stamp manifests, verify in a fresh subprocess. Reports what it did/skipped.
- `gdal_sitrep()` — exported status: installed bundle tag + GDAL version, latest release tag (network optional), gdalraster build state + which bundle it was built against (staleness), collision warnings (other `libgdal-*.dll` on PATH or already loaded), actionable next steps.
- `gdal_update()` — sugar for `gdal_setup(update = TRUE)`: overwrite bundle (keeps the move-aside fix already in the working tree), rebuild, re-vendor.

Plumbing:
- `gdal_install_runtime()` — was `install_gdal_runtime()`; now idempotent by default (skip + message when the installed tag matches; `force = TRUE` to reinstall). Keeps `tag`/`local_zip`/`fallback_zip`.
- `gdal_build_gdalraster()` — was `install_gdalraster()`; build + vendor + stamp; `user_lib = TRUE` shortcut replaces the `.libPaths()[1]` footgun.
- `gdal_verify()` — was `verify_gdalraster_runtime()`; runs in a fresh subprocess (`Rscript`) so verification proves the self-contained contract and never pollutes the calling session.
- `gdal_home()` — kept; option/env overrides documented (drop `configure_gdal_home()`).
- `gdal_enable_python()` — session helper setting `PYTHONPATH` to the vendored `inst/python` for embedded-python algorithms (the one thing upstream `.onLoad` cannot cover).
- `gdal_uninstall()` — remove bundle and isolated library.

Deleted outright: `load_gdal_dll()`, `load_gdalraster()`, `activate_gdal_runtime()` (reduced to internal build-time env scoping via `withr`), `add_gdal_rprofile_hook()`, `gdal_rprofile_snippet()`, `configure_gdal_home()`, the `.onLoad` auto-bootstrap and `startup_*` machinery ([R/startup_hook.R](R/startup_hook.R), [R/startup_status.R](R/startup_status.R)). `.onAttach` shrinks to a one-line ready/not-ready summary pointing at `gdal_sitrep()`.

## Version/provenance manifests (enables idempotency + staleness)

- Bundle: `MANIFEST.dcf` in `gdal_home` written at install (bundle tag, GDAL version, asset name, date); CI additionally embeds one in the zip via [tools/collect_dlls.sh](tools/collect_dlls.sh) (install falls back to stamping from the release tag when absent).
- Built package: `gdalraster.windows-build.dcf` inside the installed gdalraster (bundle tag built against, date, R/toolchain versions).
- `gdal_sitrep()`/`gdal_setup()` compare these to detect "runtime upgraded, rebuild needed" and "newer bundle release available".

## Files

- Rewrite [R/gdal_runtime.R](R/gdal_runtime.R) into `R/gdal_setup.R`, `R/gdal_runtime.R` (bundle install), `R/gdal_build.R` (build + vendor), `R/gdal_sitrep.R`, `R/manifest.R`; keep the move-aside/stale-dir code from the working tree.
- Slim [R/zzz.R](R/zzz.R); delete startup hook/status files; update [R/utils_pkg.R](R/utils_pkg.R), [R/aaa.R](R/aaa.R).
- Tests: rewrite [tests/testthat/test-gdal-runtime.R](tests/testthat/test-gdal-runtime.R) around the new units (manifest read/write, idempotent skip, vendor copy, sitrep states with fixtures); keep release-asset and stale-dir tests.
- Docs: rewrite all four vignettes + README around the new two-call flow (`pak::pak(...); gdalraster.windows::gdal_setup()` then plain `library(gdalraster)` forever); update [AGENTS.md](AGENTS.md) primary flow and responsibility split; NEWS.md 0.4.0 entry.
- CI: update [.github/workflows/e2e.yml](.github/workflows/e2e.yml) to the new API — the decisive e2e assertion becomes: after `gdal_setup()`, a *fresh* `Rscript` with no helpers runs `library(gdalraster)` and gets a non-empty algorithm registry plus a working `driver gpkg validate`.

## Out of scope / preserved

- GDAL bundle CI build itself ([.github/workflows/build.yml](.github/workflows/build.yml), [tools/build_gdal.sh](tools/build_gdal.sh)) unchanged except the zip manifest addition.
- The uncommitted self-lock overwrite fix stays (bundle replacement still needs it).
- Non-destructive defaults per AGENTS.md: isolated library remains the default target.