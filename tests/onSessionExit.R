message("*** onSessionExit() ...")

## Registering onSessionExit() when R.utils is only loaded (not attached)
stopifnot(!is.element("package:R.utils", search()))
called <- FALSE
R.utils::onSessionExit(function() called <<- TRUE)
stopifnot(
  is.element("R.utils", loadedNamespaces()),
  !is.element("package:R.utils", search()),
  exists(".Last", envir = .GlobalEnv, mode = "function", inherits = FALSE),
  identical(attr(get(".Last", envir = .GlobalEnv, inherits = FALSE), "finalizeSession"), TRUE)
)

## Verify .Last() executes onSessionExit() hooks when R.utils is not attached
get(".Last", envir = .GlobalEnv, inherits = FALSE)()
stopifnot(isTRUE(called))


## Verify in fresh Rscript subprocesses (loaded vs attached)
rscript <- file.path(R.home("bin"), "Rscript")
run_rscript <- function(expr) {
  out <- system2(rscript, args = c("--no-init-file", "--no-restore", "-e", shQuote(expr)), stdout = TRUE, stderr = TRUE)
  status <- attr(out, "status")
  if (!is.null(status) && status != 0L) {
    stop(sprintf("Rscript exited with status %d: %s", status, paste(out, collapse = "\n")))
  }
  out
}

## 1. Loaded only (R.utils::onSessionExit)
out <- run_rscript("R.utils::onSessionExit(function() cat('bye-loaded\\n'))")
print(out)
stopifnot(any(grepl("bye-loaded", out, fixed = TRUE)))

## 2. Attached (library(R.utils); onSessionExit)
out <- run_rscript("suppressMessages(library('R.utils')); onSessionExit(function() cat('bye-attached\\n'))")
print(out)
stopifnot(any(grepl("bye-attached", out, fixed = TRUE)))

## 3. Pre-existing .Last() preserved when R.utils is only loaded
out <- run_rscript(".Last <- function() cat('orig-last\\n'); R.utils::onSessionExit(function() cat('bye-hook\\n'))")
print(out)
idx_hook <- which(grepl("bye-hook", out, fixed = TRUE))
idx_orig <- which(grepl("orig-last", out, fixed = TRUE))
stopifnot(length(idx_hook) == 1L, length(idx_orig) == 1L, idx_hook < idx_orig)

## 4. Unloading R.utils namespace does not reload it or error at session exit
out <- run_rscript("R.utils::onSessionExit(function() cat('should-not-run\\n')); unloadNamespace('R.utils'); cat('unloaded\\n')")
print(out)
stopifnot(
  any(grepl("unloaded", out, fixed = TRUE)),
  !any(grepl("should-not-run", out, fixed = TRUE))
)

message("*** onSessionExit() ... DONE")
