# Changelog

> All notable changes to this project will be documented in this file.
> The format is based on [Keep a Changelog](http://keepachangelog.com/)
> and this project adheres to [Semantic Versioning](http://semver.org/).

## [0.5.1](https://github.com/jimbrig/gdalraster.windows/compare/v0.5.0...v0.5.1)- (2026-12-09)

## Bug Fixes

- Install gdalraster LinkingTo deps in TLS gate
  ([8c32ced](https://github.com/jimbrig/gdalraster.windows/commit/8c32ced7af930994e9de1c0e233c477012c534cf)) -
  (Jimmy Briggs)
- Apply GDAL libopencad MinGW io.h rename
  ([8d10732](https://github.com/jimbrig/gdalraster.windows/commit/8d107327eb9582c551f8d7c55a2acc33cea68138)) -
  (Jimmy Briggs)
- Unblock GDAL 3.13.3 builds on CMake 4.5
  ([7e7e622](https://github.com/jimbrig/gdalraster.windows/commit/7e7e62275ee52a5e2f2583d1335fe6b45fe61167)) -
  (Jimmy Briggs)

## [0.5.0](https://github.com/jimbrig/gdalraster.windows/compare/v0.4.0...v0.5.0)- (2026-08-18)

## Features

- Default porcelain to the user library for 0.5.0
  ([8c2ea1e](https://github.com/jimbrig/gdalraster.windows/commit/8c2ea1e5cf8e0d5b384da75239cacb3c2265ece6)) -
  (Jimmy Briggs)

## [0.4.0](https://github.com/jimbrig/gdalraster.windows/compare/v0.3.1...v0.4.0)- (2026-08-09)

## Bug Fixes

- Ship Parquet smoke fixture for gdal_verify
  ([608dc51](https://github.com/jimbrig/gdalraster.windows/commit/608dc519fff9d29b32aa83045fa72952d262f32f)) -
  (Jimmy Briggs)
- Create Parquet verify fixture via vectortranslate
  ([6b6955e](https://github.com/jimbrig/gdalraster.windows/commit/6b6955e128bd83f3d375ff8b2337362366c11ae9)) -
  (Jimmy Briggs)
- Use OFTInteger in Parquet/GPKG verify fixtures
  ([6af7fd6](https://github.com/jimbrig/gdalraster.windows/commit/6af7fd6f7d3e03b1a8e9897e8d385429d4cee69d)) -
  (Jimmy Briggs)
- Sync installed gdalraster gdal/ and proj/ data with the bundle share
  data
  ([8fb2ca5](https://github.com/jimbrig/gdalraster.windows/commit/8fb2ca533308c6922a56e018e3c35435fc2ba8ec)) -
  (Jimmy Briggs)
- Move aside self-locked runtime DLLs during overwrite instead of
  failing
  ([1e0278a](https://github.com/jimbrig/gdalraster.windows/commit/1e0278a952b62f455cc31d6842a339bac607f1d4)) -
  (Jimmy Briggs)

## Documentation

- Finalize 0.4.0 NEWS for GDAL 3.13.2 static Arrow
  ([9aeb2f6](https://github.com/jimbrig/gdalraster.windows/commit/9aeb2f6c2bec8ff1e56e905b1ef34603bfc7cd5a)) -
  (Jimmy Briggs)
- **dev:** Maintainer machine-state snapshot and move-aside repro script
  ([a1a42c1](https://github.com/jimbrig/gdalraster.windows/commit/a1a42c18e1f8646a13b784928dbdf2502a884a55)) -
  (Jimmy Briggs)

## Features

- Make gdalraster installs self-contained
  ([06b9024](https://github.com/jimbrig/gdalraster.windows/commit/06b90249a3828a9af30849b7146beb63ee39c6fa)) -
  (Jimmy Briggs)

## [0.3.1](https://github.com/jimbrig/gdalraster.windows/compare/v0.3.0...v0.3.1)- (2026-07-04)

## Bug Fixes

- **gdal:** Disable PDF driver to fix DLL init failure; restore
  HDF5/NetCDF; gate bundles on loadability
  ([a4c01ac](https://github.com/jimbrig/gdalraster.windows/commit/a4c01ac2dc7c10a78a618b2c51dce60a88147c6c)) -
  (Jimmy Briggs)
- Disable HDF5, NetCDF, Poppler in GDAL build to fix DLL init failure
  ([66f4c77](https://github.com/jimbrig/gdalraster.windows/commit/66f4c77167aea839fb2947974c9ed2d5536a0a0f)) -
  (copilot-swe-agent\[bot\])
- Authenticate GitHub API requests and harden asset selection (#21
  review)
  ([c661683](https://github.com/jimbrig/gdalraster.windows/commit/c661683ffafe8833befe24cbe17affef22b976e7)) -
  (Jimmy Briggs)
- Resolve “latest” runtime by scanning releases for bundle assets
  ([0c3fbb3](https://github.com/jimbrig/gdalraster.windows/commit/0c3fbb38e6841462c58c81b89b32c849b9c77892)) -
  (Jimmy Briggs)

## Documentation

- **readme:** Add e2e workflow badge
  ([93f31fb](https://github.com/jimbrig/gdalraster.windows/commit/93f31fbe0f0ab876481ef8b8e2a46d1e44632e29)) -
  (Jimmy Briggs)
- Unwrap hard-wrapped markdown in new dev docs and NEWS; archive
  reference material under dev/archive (local-only)
  ([28d5e16](https://github.com/jimbrig/gdalraster.windows/commit/28d5e16d93f61ed722c1ed1095b85920c4f34f1d)) -
  (Jimmy Briggs)
- **dev:** Add full-picture narrative and windows dll/abi deep dive;
  update troubleshooting and toolchain notes for the 1114 failure class
  ([62abd21](https://github.com/jimbrig/gdalraster.windows/commit/62abd2145ea6d77a0cca741e8b04778c0208b1b0)) -
  (Jimmy Briggs)

## Features

- Preflight Rtools check in install_gdalraster() via pkgbuild; document
  prerequisites in README, getting-started, and help pages
  ([e7d08b7](https://github.com/jimbrig/gdalraster.windows/commit/e7d08b713734b7128e147b73f2dc7730c49798b9)) -
  (Jimmy Briggs)
- **cicd:** Scheduled upstream GDAL check and e2e verification workflow
  ([\#20](https://github.com/jimbrig/gdalraster.windows/issues/20))
  ([d87de00](https://github.com/jimbrig/gdalraster.windows/commit/d87de0090ab2dc0fd15491f7365cf65b320878a4)) -
  (Jimmy Briggs)

## Refactoring

- **docs:** Move importFrom tags to the functions that use them
  ([576b89a](https://github.com/jimbrig/gdalraster.windows/commit/576b89a159ce444128730ca6f74c401c016e24d8)) -
  (Jimmy Briggs)
- Move shared constants to R/aaa.R using dot-prefixed convention
  ([8eb0f46](https://github.com/jimbrig/gdalraster.windows/commit/8eb0f46683c5b7ea475025b1fdd5f75a4bf6bbaf)) -
  (Jimmy Briggs)
- Centralize repo slugs, asset patterns, and dll naming in R/constants.R
  ([4b908ba](https://github.com/jimbrig/gdalraster.windows/commit/4b908ba87a567c092552b966f492d4549ae5f4e5)) -
  (Jimmy Briggs)

## [0.3.0](https://github.com/jimbrig/gdalraster.windows/compare/gdal-v3.13.1...v0.3.0)- (2026-07-03)

## Bug Fixes

- Address Copilot PR review - relative manifest icon paths, typo, GDAL
  release date
  ([\#19](https://github.com/jimbrig/gdalraster.windows/issues/19))
  ([c7cf874](https://github.com/jimbrig/gdalraster.windows/commit/c7cf87490fc0080022f141ea35ce5907e9fde9ac)) -
  (Jimmy Briggs)
- **dev:** Gh_labels.R passes named vectors to use_github_labels()
  ([1366d9d](https://github.com/jimbrig/gdalraster.windows/commit/1366d9d6ede3c355fe2c1b0f137f8dd985a93f15)) -
  (Jimmy Briggs)
- **dev:** Address PR review - Rbuildignore regex and tribble refactor
  ([\#19](https://github.com/jimbrig/gdalraster.windows/issues/19))
  ([5c4bc4e](https://github.com/jimbrig/gdalraster.windows/commit/5c4bc4eefc3035d3c4e0f24994d06275649a42a9)) -
  (Jimmy Briggs)
- Prevent msodbcsql17 linkage in bundle; harden runtime activation and
  overwrite installs
  ([f20ebb2](https://github.com/jimbrig/gdalraster.windows/commit/f20ebb253f0067338f195b909f2c5df903220bc9)) -
  (Jimmy Briggs)
- Install_gdalraster uses repos=NULL for local tarball install
  ([\#11](https://github.com/jimbrig/gdalraster.windows/issues/11))
  ([bddba7a](https://github.com/jimbrig/gdalraster.windows/commit/bddba7ae6c1b113413f910ebb1c05eb6ea382b07)) -
  (copilot-swe-agent\[bot\])

## Documentation

- Clarify GitHub Actions badge labels
  ([3b5bbb4](https://github.com/jimbrig/gdalraster.windows/commit/3b5bbb486fcb1db5ce116d1618685c092d17ee65)) -
  (Jimmy Briggs)
- **sync:** Align tooling and maintainer docs with current bundle
  contract
  ([47abdd6](https://github.com/jimbrig/gdalraster.windows/commit/47abdd6c343e194ee8766369492f4e96d10cc48b)) -
  (Jimmy Briggs)
- **man:** Regenerate install_gdalraster() help (upgrade/repos params)
  ([ceec7d9](https://github.com/jimbrig/gdalraster.windows/commit/ceec7d971e67b00a515cfeb82df7c067f498db6d)) -
  (Jimmy Briggs)
- **readme:** Verified technical claims and comprehensive link pass
  ([\#15](https://github.com/jimbrig/gdalraster.windows/issues/15))
  ([5bb4e08](https://github.com/jimbrig/gdalraster.windows/commit/5bb4e083fa8998a4eab32eb3644d97d91b6791eb)) -
  (Jimmy Briggs)
- **vignettes:** Migrate vignettes to Quarto with revamped content (#14,
  \#15)
  ([20a31ad](https://github.com/jimbrig/gdalraster.windows/commit/20a31ad961ed7e545aa45a8fdc959882da29fc08)) -
  (Jimmy Briggs)

## Features

- **pkgdown:** Branded site theme, hex logo, and favicons
  ([\#16](https://github.com/jimbrig/gdalraster.windows/issues/16))
  ([46754cb](https://github.com/jimbrig/gdalraster.windows/commit/46754cb03c9bf2d107c30ad04c8a81956bb6dda7)) -
  (Jimmy Briggs)

## Styling

- **docs:** Remove hard-wrapped mid-sentence line breaks in markdown
  prose
  ([3849c6b](https://github.com/jimbrig/gdalraster.windows/commit/3849c6b77315801ee32faf4426b2a807857c214c)) -
  (Jimmy Briggs)

## Testing

- Fix repos-capture test from \#12 (mock utils via .package; preserve
  NULL in capture list)
  ([7e64a1a](https://github.com/jimbrig/gdalraster.windows/commit/7e64a1ab009e9ef1a41e991dd7c943cee7bc8196)) -
  (Jimmy Briggs)

## [gdal-v3.13.1](https://github.com/jimbrig/gdalraster.windows/compare/gdal-v3.13.0...gdal-v3.13.1)- (2026-06-09)

## DevOps

- **build:** Scope CI to GDAL bundle only; always produce durable
  artifacts
  ([c64aaae](https://github.com/jimbrig/gdalraster.windows/commit/c64aaae77d7f2cffc9800533b0b61e84cefe4722)) -
  (Jimmy Briggs)
- **pkgdown:** Add GitHub Actions workflow to build and deploy pkgdown
  site
  ([3922d9e](https://github.com/jimbrig/gdalraster.windows/commit/3922d9e1f796f71572b08883130037f7192caa11)) -
  (Jimmy Briggs)
- **workflows:** Add R CMD CHECK workflow and update README badges
  ([b023b98](https://github.com/jimbrig/gdalraster.windows/commit/b023b98955c14f52f4cf618821e2eb5386134f28)) -
  (Jimmy Briggs)
- **changelog:** Run changelog workflow on pushes/PRs and bump actions
  versions
  ([bbb711a](https://github.com/jimbrig/gdalraster.windows/commit/bbb711a3900d959019c24319a150471aacdd5157)) -
  (Jimmy Briggs)
- Add Windows R CMD CHECK workflow
  ([44a366c](https://github.com/jimbrig/gdalraster.windows/commit/44a366c281e98ecef759513d481be49d77a8035e)) -
  (Jimmy Briggs)

## Documentation

- Promote technical docs to published vignettes; fix \#2 and \#5 code
  paths
  ([07b27f5](https://github.com/jimbrig/gdalraster.windows/commit/07b27f597f015da9d25c3aa4feada50490450fe7)) -
  (Jimmy Briggs)
- Address review feedback - clarify fallback_zip default,
  namespace-qualify troubleshooting calls
  ([a69ed0f](https://github.com/jimbrig/gdalraster.windows/commit/a69ed0f08be46b9b737375459c1865ed8b0c179e)) -
  (Jimmy Briggs)
- Refresh all docs for embedded-python runtime layer and offline install
  ([c54717e](https://github.com/jimbrig/gdalraster.windows/commit/c54717e917c3ace01228ba1409cfa6823c465405)) -
  (Jimmy Briggs)
- **readme:** Fix R CMD CHECK badge link and add pkgdown badge
  ([10fee19](https://github.com/jimbrig/gdalraster.windows/commit/10fee19e7de30ca80c177be3235c31fbc2183075)) -
  (Jimmy Briggs)
- Rewrite README with comprehensive Windows GDAL runtime guide
  ([e9de2e9](https://github.com/jimbrig/gdalraster.windows/commit/e9de2e99ebea68cb6861042b9aaaf6e55cef3a26)) -
  (Jimmy Briggs)
- Add in-depth Windows GDAL runtime guides and update package docs
  ([0fac782](https://github.com/jimbrig/gdalraster.windows/commit/0fac7829cb0e58d53cc0445de057589fc3617064)) -
  (Jimmy Briggs)

## Features

- Bundle pure-python osgeo_utils and expose via PYTHONPATH at runtime
  activation
  ([3cba16f](https://github.com/jimbrig/gdalraster.windows/commit/3cba16f5b22b0e881ff11479dfed2582d2cb84e1)) -
  (Jimmy Briggs)
- **startup:** Add runtime bootstrap and startup sitrep, streamline
  verification
  ([77048b3](https://github.com/jimbrig/gdalraster.windows/commit/77048b34ad9be25ccb2b136aa78299db352b2645)) -
  (Jimmy Briggs)
  - **BREAKING CHANGE:** option and API changes:
- Option renamed: gdalraster.windows.auto_activate →
  gdalraster.windows.auto_bootstrap
- verify_gdalraster_runtime signature/behavior changed: now returns
  TRUE/FALSE (not a list) and accepts a new quiet argument; callers
  relying on the old return structure must be updated.
- Startup sitrep display is now controlled by
  options(gdalraster.windows.startup.sitrep).
- **startup:** Add .Rprofile hook to preload GDAL DLL and manage
  gdalraster lib
  ([5a55159](https://github.com/jimbrig/gdalraster.windows/commit/5a55159d192b36b9b747dfac6a85fa5ceefb5d4f)) -
  (Jimmy Briggs)
- **gdal:** Add local and fallback zip support to install_gdal_runtime
  ([a4c1445](https://github.com/jimbrig/gdalraster.windows/commit/a4c1445cd5f11b70ee5dc08f2aa1793020d7a9e2)) -
  (Jimmy Briggs)

## Testing

- Add Windows clean-room e2e tests, helpers, and README docs
  ([a0378d0](https://github.com/jimbrig/gdalraster.windows/commit/a0378d034f048713d2dde5088dab3934cb0a4ab3)) -
  (Jimmy Briggs)

## [gdal-v3.13.0](https://github.com/jimbrig/gdalraster.windows/tree/gdal-v3.13.0)- (2026-05-23)

## Bug Fixes

- **gdalraster:** Add –no-test-load to source install to avoid test-load
  failures
  ([326f2c2](https://github.com/jimbrig/gdalraster.windows/commit/326f2c2d752729abac7770e8ee2010c682adbc45)) -
  (Jimmy Briggs)
- **gdalraster:** Make source install more robust and improve error
  reporting
  ([0202c66](https://github.com/jimbrig/gdalraster.windows/commit/0202c6684b19440dfe3d07c1c879fac2729d664b)) -
  (Jimmy Briggs)
- **ci:** Run R CMD INSTALL via Rscript system2
  ([116f093](https://github.com/jimbrig/gdalraster.windows/commit/116f093020cd110f9f8bf18edfd90d6ff67683ff)) -
  (Jimmy Briggs)
- **ci:** Make dependency leak gate bundle-aware
  ([35c4f0d](https://github.com/jimbrig/gdalraster.windows/commit/35c4f0d3159791f98e0e829513ae3c18f08ace6b)) -
  (Jimmy Briggs)
- **ci:** Use valid MSYS2 libspatialite package name
  ([b0aa88b](https://github.com/jimbrig/gdalraster.windows/commit/b0aa88b0b8afd6d4e5224b18a23a9e4811ce5db8)) -
  (Jimmy Briggs)
- **ci:** Harden ntldd dependency parsing in collect step
  ([693ca2d](https://github.com/jimbrig/gdalraster.windows/commit/693ca2d81ccee449ab05b5cd11918e9892cabe06)) -
  (Jimmy Briggs)
- **ci:** Harden GDAL workflow for portable runtime validation
  ([c24abe7](https://github.com/jimbrig/gdalraster.windows/commit/c24abe76cba921c16f3864550f234cf6dc631a8d)) -
  (Jimmy Briggs)
- **ci:** Align GDAL workflow with validated dependency closure
  ([db5b717](https://github.com/jimbrig/gdalraster.windows/commit/db5b7175e496a116979f88a66fd0aeadb31058c7)) -
  (Jimmy Briggs)
- Add missing MSYS2 deps (PROJ, libxml2, xerces-c, deflate, tiff,
  geotiff, curl, sqlite, zlib) and fix hardcoded R.exe paths
  ([ec26905](https://github.com/jimbrig/gdalraster.windows/commit/ec269050599acaefea9c3b97e59a89a97f4ff94d)) -
  (Jimmy Briggs)
- Update GDAL build scripts and paths
  ([2280f93](https://github.com/jimbrig/gdalraster.windows/commit/2280f9390283acea96513f9dc0442de062435241)) -
  (Jimmy Briggs)

## Configuration

- **.cursor:** Add MCP server config and scaffold cursor directories
  ([84318da](https://github.com/jimbrig/gdalraster.windows/commit/84318dac52e12ee4a2d56348509584796aa6901c)) -
  (Jimmy Briggs)

## Documentation

- Refresh maintainer docs, AGENTS guidance, and README
  ([e7beb45](https://github.com/jimbrig/gdalraster.windows/commit/e7beb450ef387a3d2b4bddddc1d0d9c58f62156e)) -
  (Jimmy Briggs)
- Add curated maintainer docs and overhaul top-level README
  ([bbd3a74](https://github.com/jimbrig/gdalraster.windows/commit/bbd3a74073a770c4dadb65e1199b61edfee44245)) -
  (Jimmy Briggs)
- **changelog:** Add GitHub Action to generate and push CHANGELOG.md
  ([3da74a8](https://github.com/jimbrig/gdalraster.windows/commit/3da74a8d35e926cca2b674d38225091f61ff67c2)) -
  (Jimmy Briggs)

## Features

- **gdal:** Add local and fallback zip support to install_gdal_runtime
  ([74a069f](https://github.com/jimbrig/gdalraster.windows/commit/74a069fcedebe396e29b10abfebaefd453aaebd8)) -
  (Jimmy Briggs)
- **gdalraster:** Add install/load helpers and dynamic GDAL DLL
  discovery
  ([de9e869](https://github.com/jimbrig/gdalraster.windows/commit/de9e86937a73c57cf4dbc89c7643c744335feb1b)) -
  (Jimmy Briggs)
- **docs:** Add Rd man pages and update DESCRIPTION & NAMESPACE
  ([46376e6](https://github.com/jimbrig/gdalraster.windows/commit/46376e64b697ce6124d6ae214a84d1c5a93c26b3)) -
  (Jimmy Briggs)
- Add Windows GDAL runtime wrapper package and CI to build GDAL and R
  binaries
  ([373663f](https://github.com/jimbrig/gdalraster.windows/commit/373663f92ea73b7368c5f57b607026e47ae84b64)) -
  (Jimmy Briggs)

------------------------------------------------------------------------

*Changelog generated by
[git-cliff](https://github.com/orhun/git-cliff).* \*\*\*
