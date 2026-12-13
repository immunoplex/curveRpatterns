# =============================================================================
# helper-pg.R -- PostgreSQL helpers for the tests that need a database.
#
# Same pattern as the helper of curveRcore's tests: the tests are SKIPPED, not failed,
# when there is no server. Connection settings come from the libpq variables (PGHOST,
# PGPORT, PGUSER, PGPASSWORD); PSQL may name the psql executable. Every write to a
# scratch database goes through psql; R only reads. The schema is the snapshot that ships
# with curveRcore (core_schema.sql, then calib_schema.sql).
# =============================================================================

pg_psql_path <- function() {
  p <- Sys.getenv("PSQL")
  if (nzchar(p)) p else unname(Sys.which("psql"))
}

pg_snapshot_files <- function() {
  d <- system.file("sql", package = "curveRcore")
  f <- c(file.path(d, "core_schema.sql"), file.path(d, "calib_schema.sql"))
  if (nzchar(d) && all(file.exists(f))) f else character(0)
}

skip_if_no_pg <- function() {
  testthat::skip_if_not(nzchar(Sys.getenv("PGHOST")) && nzchar(pg_psql_path()),
                        "no PostgreSQL: set PGHOST (and PGPORT, PGUSER) and install psql")
  testthat::skip_if_not(requireNamespace("RPostgres", quietly = TRUE) && requireNamespace("withr", quietly = TRUE),
                        "RPostgres and withr are needed")
  testthat::skip_if_not(length(pg_snapshot_files()) == 2L, "the curveRcore schema snapshot was not found")
}

# Run psql against a database; returns list(status, out). Stops at the first error.
pg_psql <- function(db, file = NULL, sql = NULL) {
  if (is.null(file)) {   # statements go through a file, so no shell quoting is involved
    file <- tempfile(fileext = ".sql"); on.exit(unlink(file), add = TRUE)
    writeLines(sql, file)
  }
  args <- c("-v", "ON_ERROR_STOP=1", "-q", "-X", "-d", db, "-f", shQuote(file))
  out <- suppressWarnings(system2(pg_psql_path(), args, stdout = TRUE, stderr = TRUE))
  st <- attr(out, "status"); if (is.null(st)) st <- 0L
  list(status = st, out = paste(out, collapse = "\n"))
}

pg_new_db <- function(label, envir = parent.frame()) {
  name <- tolower(paste0("cp_", label, "_", Sys.getpid(), "_", sample.int(1e6, 1)))
  r <- pg_psql("postgres", sql = paste0("CREATE DATABASE ", name))
  if (r$status != 0) stop("could not create a scratch database: ", r$out)
  withr::defer(pg_psql("postgres", sql = paste0("DROP DATABASE IF EXISTS ", name, " WITH (FORCE)")), envir = envir)
  name
}

pg_snapshot_db <- function(label, envir = parent.frame()) {
  db <- pg_new_db(label, envir = envir)
  for (f in pg_snapshot_files()) {
    r <- pg_psql(db, file = f)
    if (r$status != 0) stop("loading ", basename(f), " failed: ", r$out)
  }
  db
}

pg_con <- function(db, envir = parent.frame()) {
  con <- DBI::dbConnect(RPostgres::Postgres(), dbname = db)
  withr::defer(try(DBI::dbDisconnect(con), silent = TRUE), envir = envir)
  con
}
