#' Verify the self-contained gdalraster installation
#'
#' Runs verification in fresh `Rscript --vanilla` processes. Checks the GDAL
#' Algorithm API, GEOS and CRS support, Arrow/Parquet/HDF5/netCDF driver
#' registration, a first Parquet dataset open, and the GeoPackage Python
#' validator when embedded Python has been provisioned.
#'
#' @param lib Library containing the managed `gdalraster` package. Defaults to
#'   `.libPaths()[1]`.
#' @param isolated Verify the package-managed isolated library instead of
#'   `.libPaths()[1]`. Ignored when `lib` is set.
#' @param user_lib Deprecated. `user_lib = TRUE` is now the default;
#'   `user_lib = FALSE` is equivalent to `isolated = TRUE`.
#' @param python Run the embedded-Python validation when its managed `.pth`
#'   file is ready.
#' @param quiet Suppress verification output.
#'
#' @return `TRUE` on success and `FALSE` on failure.
#' @export
gdal_verify <- function(
  lib = NULL,
  isolated = FALSE,
  user_lib = NULL,
  python = TRUE,
  quiet = FALSE
) {
  abort_if_not_windows()
  check_flag(isolated)
  check_optional_flag(user_lib)
  check_flag(python)
  check_flag(quiet)
  check_optional_string(lib)

  lib <- resolve_gdalraster_lib(lib, isolated = isolated, user_lib = user_lib)
  package_dir <- file.path(lib, "gdalraster")
  if (!dir.exists(package_dir)) {
    if (!isTRUE(quiet)) {
      cli::cli_alert_danger("{.pkg gdalraster} is not installed at {.path {package_dir}}.")
    }
    return(FALSE)
  }

  work <- tempfile("gdal-verify-")
  dir.create(work, recursive = TRUE, showWarnings = FALSE)
  withr::defer(unlink(work, recursive = TRUE, force = TRUE))
  parquet <- file.path(work, "first-open.parquet")
  run_python <- isTRUE(python) && python_is_ready(package_dir)

  fixture <- pkg_sys("extdata", "smoke.parquet")
  if (!nzchar(fixture) || !file.exists(fixture)) {
    if (!isTRUE(quiet)) {
      cli::cli_alert_danger(
        "Bundled Parquet smoke fixture is missing from {.pkg gdalraster.windows}."
      )
    }
    return(FALSE)
  }
  if (!file.copy(fixture, parquet, overwrite = TRUE)) {
    if (!isTRUE(quiet)) {
      cli::cli_alert_danger("Failed to stage the Parquet smoke fixture.")
    }
    return(FALSE)
  }

  verify <- c(
    sprintf("library(gdalraster, lib.loc = %s)", deparse(lib)),
    "algorithms <- gdalraster::gdal_global_reg_names()",
    "stopifnot(length(algorithms) > 0L)",
    "formats <- gdalraster::gdal_formats()$short_name",
    sprintf("required <- %s", deparse(.required_gdal_drivers)),
    paste0(
      "stopifnot(all(vapply(required, function(driver) ",
      "any(grepl(driver, formats, ignore.case = TRUE)), logical(1))))"
    ),
    "stopifnot(isTRUE(gdalraster::has_geos()))",
    "stopifnot(nzchar(gdalraster::srs_to_wkt('EPSG:4326')))",
    sprintf("parquet <- %s", deparse(parquet)),
    "info <- gdalraster::ogrinfo(parquet, cout = FALSE)",
    "stopifnot(length(info) > 0L)",
    if (run_python) {
      c(
        sprintf("gpkg <- %s", deparse(file.path(work, "verify.gpkg"))),
        paste0(
          "gdalraster::ogr_ds_create(",
          "format = 'GPKG', dsn = gpkg, layer = 'points', ",
          "geom_type = 'Point', fld_name = 'id', fld_type = 'OFTInteger', ",
          "return_obj = FALSE)"
        ),
        "validator <- gdalraster::gdal_alg(cmd = 'driver gpkg validate')",
        "validator$setArg('dataset', gpkg)",
        "validator$setArg('full-check', TRUE)",
        "stopifnot(isTRUE(validator$run()))",
        "validator$output()"
      )
    } else {
      "cat('embedded_python=skipped\\n')"
    },
    paste0(
      "cat('algorithms=', length(algorithms), ",
      "' drivers=', paste(required, collapse = ','), '\\n', sep = '')"
    )
  )
  checked <- run_fresh_rscript(verify)
  ok <- identical(checked$status, 0L)

  if (!isTRUE(quiet)) {
    if (ok) {
      cli::cli_alert_success("Fresh-process GDAL verification passed.")
      if (!run_python && isTRUE(python)) {
        cli::cli_alert_warning(
          "Embedded-Python validation was skipped because no ready managed {.file .pth} file was found."
        )
      }
    } else {
      cli::cli_alert_danger("Fresh-process GDAL verification failed.")
      cli::cli_inform(c("x" = "{paste(checked$output, collapse = '\n')}"))
    }
  }
  ok
}

#' @keywords internal
#' @noRd
python_is_ready <- function(package_dir) {
  target <- normalizePath(
    file.path(package_dir, "python"),
    winslash = "/",
    mustWork = FALSE
  )
  paths <- managed_python_pth_files()
  targets <- vapply(paths, pth_target, character(1))
  any(!is.na(targets) & identical_paths(targets, target))
}

#' @keywords internal
#' @noRd
run_fresh_rscript <- function(code) {
  script <- tempfile("gdal-verify-", fileext = ".R")
  withr::defer(unlink(script, force = TRUE))
  writeLines(code, script, useBytes = TRUE)
  rscript <- file.path(R.home("bin"), "Rscript.exe")
  if (!file.exists(rscript)) {
    rscript <- Sys.which("Rscript")
  }

  # capture in-memory: writing stdout/stderr to temp files then reading them
  # races with antivirus / handle release on windows ("permission denied")
  output <- withr::with_envvar(
    c(
      GDAL_DATA = NA,
      PROJ_DATA = NA,
      PROJ_LIB = NA,
      PYTHONPATH = NA,
      GDALRASTER_WINDOWS_GDAL_HOME = NA
    ),
    system2(
      rscript,
      args = c("--vanilla", shQuote(script)),
      stdout = TRUE,
      stderr = TRUE,
      wait = TRUE
    )
  )
  status <- attr(output, "status")
  if (is.null(status)) {
    status <- 0L
  }
  if (!is.character(output)) {
    output <- character()
  }
  list(status = as.integer(status), output = output)
}
