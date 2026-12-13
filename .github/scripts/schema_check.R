# =============================================================================
# schema_check.R -- CI check of the tables and columns the package reads against the
# curveRcore schema snapshot.
#
#   1. build a scratch database from the snapshot shipped with the installed curveRcore
#      (core_schema.sql, then calib_schema.sql), as curveRcore's own scratch build does;
#   2. run check_fetch_schema(): every declared table and column must exist with the
#      contract's type and nullability. A problem fails the job;
#   3. prove that the check can fail: drop a declared column, and a declared table, from a
#      second scratch database and require that the check reports both.
#
# Connection settings come from the libpq variables (PGHOST, PGPORT, PGUSER, PGPASSWORD).
# Exit status 0 = the declared uses are in the snapshot and the check is able to detect their loss.
# =============================================================================
suppressMessages({ library(curveRpatterns); library(DBI) })
stopifnot(requireNamespace("RPostgres", quietly = TRUE), requireNamespace("curveRcore", quietly = TRUE))
cat("curveRcore", as.character(utils::packageVersion("curveRcore")),
    "| curveRpatterns", as.character(utils::packageVersion("curveRpatterns")), "\n")

sql_dir <- system.file("sql", package = "curveRcore")
files <- file.path(sql_dir, c("core_schema.sql", "calib_schema.sql"))
if (!nzchar(sql_dir) || !all(file.exists(files))) stop("the schema snapshot is not in the installed curveRcore")

psql <- function(db, file = NULL, sql = NULL) {
  if (is.null(file)) { file <- tempfile(fileext = ".sql"); on.exit(unlink(file), add = TRUE); writeLines(sql, file) }
  out <- suppressWarnings(system2("psql", c("-v", "ON_ERROR_STOP=1", "-q", "-X", "-d", db, "-f", shQuote(file)),
                                  stdout = TRUE, stderr = TRUE))
  st <- attr(out, "status"); if (is.null(st)) st <- 0L
  if (st != 0L) stop("psql failed on ", db, ": ", paste(out, collapse = "\n"), call. = FALSE)
  invisible(out)
}
scratch_db <- function(name) {
  psql("postgres", sql = paste0("DROP DATABASE IF EXISTS ", name, " WITH (FORCE)"))
  psql("postgres", sql = paste0("CREATE DATABASE ", name))
  for (f in files) psql(name, file = f)
  name
}
connect <- function(db) DBI::dbConnect(RPostgres::Postgres(), dbname = db)
problems <- function(con) curveRcore::check_schema(con, schema_uses(), error = FALSE)

failed <- FALSE
db1 <- scratch_db("cp_ci_schema"); db2 <- scratch_db("cp_ci_schema_neg")
on.exit({ for (d in c(db1, db2)) try(psql("postgres", sql = paste0("DROP DATABASE IF EXISTS ", d, " WITH (FORCE)")), silent = TRUE) }, add = TRUE)

# ---- 2. the declared uses are in the snapshot ----------------------------------------------
con <- connect(db1)
p <- problems(con); DBI::dbDisconnect(con)
uses <- schema_uses()
cat(sprintf("declared: %d tables, %d columns\n", length(uses), sum(lengths(uses))))
if (nrow(p)) { failed <- TRUE; cat("FAIL: declared tables or columns not in the snapshot:\n"); print(p, row.names = FALSE) } else cat("ok: every declared table and column is in the snapshot\n")

# ---- 3. the check can fail -----------------------------------------------------------------
tbl <- "madi_results.calib_fit"; col <- uses[[tbl]][length(uses[[tbl]])]
tbl2 <- "madi_results.calib_loo"
psql(db2, sql = c(sprintf("ALTER TABLE %s DROP COLUMN %s CASCADE;", tbl, col), sprintf("DROP TABLE %s CASCADE;", tbl2)))
con <- connect(db2); q <- problems(con); DBI::dbDisconnect(con)
hit_col <- any(q$table == tbl & q$column == col & q$problem == "column missing")
hit_tbl <- any(q$table == tbl2 & q$problem == "table missing")
cat(sprintf("negative test: dropped column %s.%s reported: %s | dropped table %s reported: %s\n", tbl, col, hit_col, tbl2, hit_tbl))
if (!(hit_col && hit_tbl)) { failed <- TRUE; cat("FAIL: the check did not report the loss it should detect\n"); print(q, row.names = FALSE) }

quit(status = if (failed) 1L else 0L)
