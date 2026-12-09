#' Package replacement lock diagnostics (Windows)
#'
#' @keywords internal
#' @noRd
package_dll_paths <- function(package_dir) {
  if (!dir.exists(package_dir)) {
    return(character())
  }
  arch <- .Platform$r_arch
  dll_dir <- if (nzchar(arch)) {
    file.path(package_dir, "libs", arch)
  } else {
    file.path(package_dir, "libs")
  }
  if (!dir.exists(dll_dir)) {
    return(character())
  }
  normalizePath(
    list.files(dll_dir, pattern = "\\.dll$", full.names = TRUE, ignore.case = TRUE),
    winslash = "/",
    mustWork = FALSE
  )
}

#' @keywords internal
#' @noRd
gdalraster_session_locks <- function(package_dir = NULL) {
  namespace_loaded <- "gdalraster" %in% loadedNamespaces()
  importers <- if (namespace_loaded) {
    gdalraster_importers()
  } else {
    character()
  }
  mapped_dlls <- if (!is.null(package_dir) && nzchar(package_dir)) {
    package_mapped_dlls(package_dir)
  } else {
    character()
  }
  list(
    namespace_loaded = namespace_loaded,
    importers = importers,
    mapped_dlls = mapped_dlls,
    active = namespace_loaded || length(mapped_dlls) > 0L
  )
}

#' @keywords internal
#' @noRd
gdalraster_importers <- function() {
  loaded <- setdiff(loadedNamespaces(), c("gdalraster", "gdalraster.windows"))
  Filter(
    function(pkg) {
      imports <- tryCatch(
        names(getNamespaceInfo(pkg, "imports")),
        error = function(cnd) character()
      )
      "gdalraster" %in% imports
    },
    loaded
  )
}

#' @keywords internal
#' @noRd
package_mapped_dlls <- function(package_dir) {
  root <- normalize_pkg_path(package_dir, mustWork = FALSE)
  if (!dir.exists(root)) {
    return(character())
  }
  paths <- vapply(getLoadedDLLs(), function(dll) dll[["path"]], character(1))
  paths <- normalize_pkg_path(unname(paths))
  paths[vapply(paths, function(path) path_is_under(path, root), logical(1))]
}

#' @keywords internal
#' @noRd
gdalraster_dll_users <- function(package_dir) {
  if (.Platform$OS.type != "windows" || !dir.exists(package_dir)) {
    return(empty_dll_users())
  }
  dll_paths <- package_dll_paths(package_dir)
  if (length(dll_paths) < 1L) {
    return(empty_dll_users())
  }
  if (!requireNamespace("ps", quietly = TRUE)) {
    return(empty_dll_users())
  }
  users <- tryCatch(
    ps::ps_shared_lib_users(
      dll_paths,
      filter = .r_process_dll_names
    ),
    error = function(cnd) empty_dll_users()
  )
  if (nrow(users) < 1L) {
    return(users)
  }
  users <- users[users$pid != Sys.getpid(), , drop = FALSE]
  if (nrow(users) < 1L) {
    return(users)
  }
  users[order(users$name, users$pid), , drop = FALSE]
}

#' @keywords internal
#' @noRd
empty_dll_users <- function() {
  data.frame(
    dll = character(),
    path = character(),
    pid = integer(),
    name = character(),
    username = character(),
    stringsAsFactors = FALSE
  )
}

#' @keywords internal
#' @noRd
format_dll_user_lines <- function(users) {
  if (is.null(users) || nrow(users) < 1L) {
    return(character())
  }
  rows <- users[!duplicated(users$pid), , drop = FALSE]
  sprintf("%s (pid=%s)", rows$name, rows$pid)
}

#' @keywords internal
#' @noRd
gdalraster_replace_lock_status <- function(package_dir) {
  session <- gdalraster_session_locks(package_dir)
  others <- gdalraster_dll_users(package_dir)
  list(
    session = session,
    others = others,
    foreign_holders = nrow(others) > 0L,
    needs_restart = isTRUE(session$active) || nrow(others) > 0L
  )
}

#' @keywords internal
#' @noRd
cli_inform_replace_lock_plan <- function(package_dir) {
  if (!dir.exists(package_dir)) {
    return(invisible(NULL))
  }
  status <- gdalraster_replace_lock_status(package_dir)
  session <- status$session
  if (isTRUE(session$namespace_loaded)) {
    cli::cli_inform(
      "{.pkg gdalraster} is loaded in this R session; the install will rename the package aside and leave this session on the previous build until you restart R."
    )
  }
  if (length(session$importers) > 0L) {
    cli::cli_inform(
      "These packages in this session import {.pkg gdalraster}: {.pkg {session$importers}}."
    )
  }
  if (length(session$mapped_dlls) > 0L) {
    cli::cli_inform(
      "This session still has {.pkg gdalraster} DLLs mapped ({.file {basename(session$mapped_dlls)}})."
    )
  }
  holders <- format_dll_user_lines(status$others)
  if (length(holders) > 0L) {
    holder_text <- paste(holders, collapse = "; ")
    cli::cli_inform(c(
      "i" = "Other R sessions also hold {.pkg gdalraster} DLLs: {holder_text}.",
      "i" = "Those sessions keep the previous build until they exit; new sessions use the updated package after install completes."
    ))
  } else if (isTRUE(session$active) && !requireNamespace("ps", quietly = TRUE)) {
    cli::cli_inform(c(
      "i" = "Install optional package {.pkg ps} to list other R sessions that hold {.pkg gdalraster} DLLs."
    ))
  }
  cli::cli_inform(c(
    "i" = "Replacement uses rename-aside on Windows; you do not need to re-run setup after success unless verification fails -- restart sessions that should pick up the new build."
  ))
  invisible(status)
}

#' @keywords internal
#' @noRd
cli_warn_after_package_replace <- function(package_dir) {
  status <- gdalraster_replace_lock_status(package_dir)
  if (!isTRUE(status$needs_restart)) {
    return(invisible(status))
  }
  holders <- format_dll_user_lines(status$others)
  holder_text <- paste(holders, collapse = ", ")
  if (isTRUE(status$session$active) && length(holders) > 0L) {
    cli::cli_alert_warning(c(
      "Updated {.pkg gdalraster} is installed, but this session and other R sessions still hold the previous DLL mapping.",
      "i" = "Restart this R session and: {holder_text}.",
      "i" = "New R sessions can use {.fn library} {.pkg gdalraster} immediately."
    ))
  } else if (isTRUE(status$session$active)) {
    cli::cli_alert_warning(c(
      "Updated {.pkg gdalraster} is installed, but this session still has the previous DLL mapping.",
      "i" = "Restart R before {.fn library} {.pkg gdalraster} in this session."
    ))
  } else if (length(holders) > 0L) {
    cli::cli_alert_warning(c(
      "Updated {.pkg gdalraster} is installed for new sessions.",
      "i" = "Restart or close other R sessions still holding DLLs: {holder_text}."
    ))
  }
  invisible(status)
}

#' @keywords internal
#' @noRd
stale_package_dir <- function(package_dir) {
  file.path(
    dirname(package_dir),
    sprintf(
      "%s%s%d-%s",
      basename(package_dir),
      .stale_package_suffix,
      Sys.getpid(),
      format(Sys.time(), "%Y%m%d%H%M%OS3")
    )
  )
}

#' @keywords internal
#' @noRd
cleanup_stale_packages <- function(package_dir) {
  parent <- dirname(package_dir)
  if (!dir.exists(parent)) {
    return(invisible(character()))
  }
  prefix <- paste0(basename(package_dir), .stale_package_suffix)
  entries <- list.files(parent, all.files = TRUE, no.. = TRUE)
  stale <- file.path(parent, entries[startsWith(entries, prefix)])
  stale <- stale[dir.exists(stale)]
  for (dir in stale) {
    unlink(dir, recursive = TRUE, force = TRUE)
  }
  invisible(stale)
}

#' @keywords internal
#' @noRd
package_replace_failure_lines <- function(package_dir) {
  users <- gdalraster_dll_users(package_dir)
  holders <- format_dll_user_lines(users)
  lines <- c(
    "Could not replace {.pkg gdalraster}; its package directory is locked harder than a mapped-DLL rename allows.",
    "i" = "The existing package was left unchanged."
  )
  if (length(holders) > 0L) {
    holder_text <- paste(holders, collapse = ", ")
    lines <- c(
      lines,
      "i" = paste0("These R processes hold package DLLs: ", holder_text, ".")
    )
  } else {
    lines <- c(
      lines,
      "i" = "Close other R sessions, IDEs, and agent runners that may be using {.pkg gdalraster}, then retry."
    )
  }
  lines <- c(
    lines,
    "i" = "On Windows, PowerToys File Locksmith or Resource Monitor can show which process keeps the directory locked."
  )
  lines
}