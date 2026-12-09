testthat::test_that("session lock helper reports inactive structure", {
  locks <- gdalraster.windows:::gdalraster_session_locks(tempdir())
  testthat::expect_named(
    locks,
    c("namespace_loaded", "importers", "mapped_dlls", "active")
  )
  testthat::expect_false(isTRUE(locks$namespace_loaded))
  testthat::expect_length(locks$importers, 0L)
  testthat::expect_length(locks$mapped_dlls, 0L)
  testthat::expect_false(isTRUE(locks$active))
})

testthat::test_that("session lock helper marks mapped DLLs as active", {
  root <- withr::local_tempdir()
  package_dir <- file.path(root, "gdalraster")
  dir.create(file.path(package_dir, "libs", "x64"), recursive = TRUE)
  dll <- file.path(package_dir, "libs", "x64", "gdalraster.dll")
  writeLines("dll", dll)

  testthat::local_mocked_bindings(
    package_mapped_dlls = function(package_dir) dll,
    .env = asNamespace("gdalraster.windows")
  )

  locks <- gdalraster.windows:::gdalraster_session_locks(package_dir)
  testthat::expect_true(isTRUE(locks$active))
  testthat::expect_identical(locks$mapped_dlls, dll)
})

testthat::test_that("package dll paths list libs under the install tree", {
  root <- withr::local_tempdir()
  package_dir <- file.path(root, "gdalraster")
  dll_dir <- if (nzchar(.Platform$r_arch)) {
    file.path(package_dir, "libs", .Platform$r_arch)
  } else {
    file.path(package_dir, "libs")
  }
  dir.create(dll_dir, recursive = TRUE)
  writeLines("a", file.path(dll_dir, "gdalraster.dll"))
  writeLines("b", file.path(dll_dir, "libgdal-39.dll"))
  writeLines("c", file.path(dll_dir, "readme.txt"))

  paths <- gdalraster.windows:::package_dll_paths(package_dir)
  testthat::expect_length(paths, 2L)
  testthat::expect_true(all(grepl("\\.dll$", paths, ignore.case = TRUE)))
  testthat::expect_length(gdalraster.windows:::package_dll_paths(tempdir()), 0L)
})

testthat::test_that("foreign dll users returns empty frame without dlls", {
  root <- withr::local_tempdir()
  package_dir <- file.path(root, "gdalraster")
  dir.create(package_dir, recursive = TRUE)
  users <- gdalraster.windows:::gdalraster_dll_users(package_dir)
  testthat::expect_s3_class(users, "data.frame")
  testthat::expect_equal(nrow(users), 0L)
})

testthat::test_that("format_dll_user_lines dedupes by pid", {
  users <- data.frame(
    dll = c("a.dll", "b.dll"),
    path = c("C:/a.dll", "C:/b.dll"),
    pid = c(101L, 101L),
    name = c("Rterm.exe", "Rterm.exe"),
    username = c("u", "u"),
    stringsAsFactors = FALSE
  )
  lines <- gdalraster.windows:::format_dll_user_lines(users)
  testthat::expect_identical(lines, "Rterm.exe (pid=101)")
  testthat::expect_length(gdalraster.windows:::format_dll_user_lines(NULL), 0L)
})

testthat::test_that("replace failure lines include holders when mocked", {
  root <- withr::local_tempdir()
  package_dir <- file.path(root, "gdalraster")
  dir.create(package_dir)

  testthat::local_mocked_bindings(
    gdalraster_dll_users = function(package_dir) {
      data.frame(
        dll = "gdalraster.dll",
        path = file.path(package_dir, "libs", "x64", "gdalraster.dll"),
        pid = 4242L,
        name = "Rterm.exe",
        username = "tester",
        stringsAsFactors = FALSE
      )
    },
    .env = asNamespace("gdalraster.windows")
  )

  lines <- gdalraster.windows:::package_replace_failure_lines(package_dir)
  testthat::expect_true(any(grepl("left unchanged", lines, fixed = TRUE)))
  testthat::expect_true(any(grepl("Rterm.exe \\(pid=4242\\)", lines)))
  testthat::expect_true(any(grepl("File Locksmith", lines, fixed = TRUE)))
})

testthat::test_that("stale package siblings are removed opportunistically", {
  root <- withr::local_tempdir()
  target <- file.path(root, "gdalraster")
  dir.create(target)
  stale <- file.path(
    root,
    paste0("gdalraster", gdalraster.windows:::.stale_package_suffix, "cleanup-test")
  )
  dir.create(stale)
  writeLines("orphan", file.path(stale, "marker.txt"))
  keep <- file.path(root, "gdalraster.other")
  dir.create(keep)

  cleaned <- gdalraster.windows:::cleanup_stale_packages(target)

  testthat::expect_false(dir.exists(stale))
  testthat::expect_true(dir.exists(keep))
  testthat::expect_true(any(grepl("cleanup-test", cleaned, fixed = TRUE)))
})

testthat::test_that("replace_package_tree cleans prior stale dirs then installs", {
  root <- withr::local_tempdir()
  staged <- file.path(root, "stage", "gdalraster")
  target <- file.path(root, "library", "gdalraster")
  dir.create(staged, recursive = TRUE)
  dir.create(target, recursive = TRUE)
  writeLines("new", file.path(staged, "marker"))
  writeLines("old", file.path(target, "marker"))
  orphan <- file.path(
    dirname(target),
    paste0("gdalraster", gdalraster.windows:::.stale_package_suffix, "old-pid")
  )
  dir.create(orphan)
  writeLines("stale", file.path(orphan, "x"))

  gdalraster.windows:::replace_package_tree(staged, target)

  testthat::expect_identical(readLines(file.path(target, "marker")), "new")
  testthat::expect_false(dir.exists(staged))
  testthat::expect_false(dir.exists(orphan))
  testthat::expect_length(
    list.files(
      dirname(target),
      pattern = paste0("^gdalraster\\", gdalraster.windows:::.stale_package_suffix)
    ),
    0L
  )
})

testthat::test_that("replace_package_tree aborts cleanly on hard lock", {
  testthat::skip_if_not(.Platform$OS.type == "windows")

  root <- withr::local_tempdir()
  staged <- file.path(root, "stage", "gdalraster")
  target <- file.path(root, "library", "gdalraster")
  dir.create(staged, recursive = TRUE)
  dir.create(target, recursive = TRUE)
  writeLines("new", file.path(staged, "marker"))
  writeLines("old", file.path(target, "marker"))

  locked <- file.path(target, "held.bin")
  writeBin(as.raw(1:32), locked)
  connection <- file(locked, open = "r+b")
  withr::defer(close(connection))

  testthat::expect_error(
    gdalraster.windows:::replace_package_tree(staged, target),
    "Could not replace|locked"
  )
  testthat::expect_true(dir.exists(target))
  testthat::expect_identical(readLines(file.path(target, "marker")), "old")
  testthat::expect_true(dir.exists(staged))
})

testthat::test_that("post-replace warning fires when session locks are active", {
  root <- withr::local_tempdir()
  package_dir <- file.path(root, "gdalraster")
  dir.create(package_dir)

  testthat::local_mocked_bindings(
    gdalraster_replace_lock_status = function(package_dir) {
      list(
        session = list(
          namespace_loaded = TRUE,
          importers = character(),
          mapped_dlls = character(),
          active = TRUE
        ),
        others = gdalraster.windows:::empty_dll_users(),
        foreign_holders = FALSE,
        needs_restart = TRUE
      )
    },
    .env = asNamespace("gdalraster.windows")
  )

  testthat::expect_message(
    gdalraster.windows:::cli_warn_after_package_replace(package_dir),
    "Restart R"
  )
})

testthat::test_that("run_fresh_rscript captures output without temp .out files", {
  testthat::skip_if_not(.Platform$OS.type == "windows")
  result <- gdalraster.windows:::run_fresh_rscript("cat('verify-ok\\n')")
  testthat::expect_identical(result$status, 0L)
  testthat::expect_true(any(grepl("verify-ok", result$output, fixed = TRUE)))
})
