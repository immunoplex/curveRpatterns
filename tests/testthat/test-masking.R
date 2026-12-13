# =============================================================================
# test-masking.R -- the masking rules for what the package publishes (design note,
# section 9.8; decisions 30, 37 and 58). The repository is public, so its content is
# searched for what must not appear in it.
#
# Two lists:
#  * the PUBLIC rules below (in the repository): project numbers other than the two
#    allowed, dates of analysis in the form of a day, e-mail addresses,
#    host names and file paths, and, in the cards and the topics made from them, the
#    names of the antigens and functional readouts of the data;
#  * a PRIVATE list of study and programme names, antigen and analyte names, host names
#    and people, which is NOT in the repository (a
#    public file of names would publish them). It is read from the file named by the
#    environment variable CURVERPATTERNS_PRIVATE_TERMS, or from tests/testthat/private_terms.txt
#    when that file exists (it is not committed); one term per line, matched without
#    regard to case as a whole word. The test is skipped when there is no list, and CI
#    reads the list from a repository secret.
#
# General terms stay (decision 37): the names of antibody classes in a general statement, and
# the name of a published reference standard. A hit is read by a person and the sentence is
# changed, not the rule, unless the rule is wrong.
# =============================================================================

ALLOWED_PROJECTS <- c("17", "50")

# what is searched: the cards and topics (strict), the literature notes and the R sources and
# tests where the source tree is present (general rules only)
cards_txt <- function() {
  f <- c(list.files(.pe_card_dir(), full.names = TRUE),
         list.files(system.file("topics", "patterns", package = "curveRpatterns"), full.names = TRUE))
  stats::setNames(lapply(f, function(x) readLines(x, warn = FALSE, encoding = "UTF-8")), basename(f))
}
lit_txt <- function() {
  f <- list.files(system.file("topics", "literature", package = "curveRpatterns"), full.names = TRUE)
  stats::setNames(lapply(f, function(x) readLines(x, warn = FALSE, encoding = "UTF-8")), basename(f))
}
source_txt <- function() {
  roots <- c(testthat::test_path("..", "..", "R"), testthat::test_path("..", "..", "tests", "testthat"))
  f <- unlist(lapply(roots[dir.exists(roots)], list.files, pattern = "[.]R$", full.names = TRUE))
  f <- f[basename(f) != "test-masking.R"]            # this file names the rules
  stats::setNames(lapply(f, function(x) readLines(x, warn = FALSE, encoding = "UTF-8")), basename(f))
}
hits <- function(files, pattern, ignore.case = TRUE) {
  out <- character()
  for (n in names(files)) {
    i <- grep(pattern, files[[n]], ignore.case = ignore.case, perl = TRUE)
    if (length(i)) out <- c(out, sprintf("%s:%d: %s", n, i, substr(trimws(files[[n]][i]), 1, 90)))
  }
  out
}

GENERAL_RULES <- c(
  analysis_date     = "\\b20\\d\\d-\\d\\d-\\d\\d\\b",
  email             = "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}",
  host_or_path      = "\\b[a-z0-9-]+\\.(c|cluster)\\.[a-z0-9.-]+\\.edu\\b|[A-Za-z]:[\\\\/]Users|/home/[a-z]|/Users/[A-Za-z]",
  secret_word       = "(password|passwd|secret|api[_-]?key|token)\\s*[:=]\\s*\\S+"
)
CARD_RULES <- c(
  antigen_names     = "\\b(diphtheria|polio|poliovirus|pentamer|tetanus toxoid)\\b",
  readout_names     = "\\b(ADNP|ADCP|ADCD|ADCC|ADCT)\\b"
)

project_numbers <- function(files) {
  out <- character()
  for (n in names(files)) for (i in seq_along(files[[n]])) {
    m <- regmatches(files[[n]][i], gregexpr("(?i)\\bprojects?\\s+(\\d+(\\s*(,|and|to)\\s*\\d+)*)", files[[n]][i], perl = TRUE))[[1]]
    for (x in m) {
      nums <- regmatches(x, gregexpr("\\d+", x))[[1]]
      if (any(!nums %in% ALLOWED_PROJECTS)) out <- c(out, sprintf("%s:%d: %s", n, i, x))
    }
  }
  out
}

test_that("the cards and the topics hold no antigen name or functional-readout name of the data", {
  cf <- cards_txt()
  expect_gt(length(cf), 30L)
  for (r in names(CARD_RULES)) expect_identical(hits(cf, CARD_RULES[[r]]), character(0), info = r)
})

test_that("no project number other than 17 and 50 appears in the cards, topics, notes, code or tests", {
  files <- c(cards_txt(), lit_txt(), source_txt())
  expect_identical(project_numbers(files), character(0))
})

test_that("the general rules find nothing in the cards, topics, literature notes, code or tests", {
  files <- c(cards_txt(), lit_txt(), source_txt())
  for (r in names(GENERAL_RULES)) {
    # a DOI or a URL is not a host; a reference's e-mail does not occur in these files
    expect_identical(hits(files, GENERAL_RULES[[r]]), character(0), info = r)
  }
})

test_that("the rules find what they should (the rules are tested against known bad text)", {
  bad <- list(a = c("In the study, project 118 gave 3 curves", "contact me@dartmouth.edu on 2026-11-30",
                    "host db-01.c.example-site.edu", "path C:/Users/someone/x", "password = hunter2",
                    "ADNP and polio"))
  expect_length(hits(bad, GENERAL_RULES[["email"]]), 1L)
  expect_length(hits(bad, GENERAL_RULES[["analysis_date"]]), 1L)
  expect_length(hits(bad, GENERAL_RULES[["host_or_path"]]), 2L)
  expect_length(hits(bad, GENERAL_RULES[["secret_word"]]), 1L)
  expect_length(hits(bad, CARD_RULES[["antigen_names"]]), 1L)
  expect_length(hits(bad, CARD_RULES[["readout_names"]]), 1L)
  expect_length(project_numbers(bad), 1L)
  ok <- list(a = c("In projects 17 and 50 the curves", "project 17, project 50"))
  expect_identical(project_numbers(ok), character(0))
})

test_that("the private list of names finds nothing (skipped when there is no list)", {
  f <- Sys.getenv("CURVERPATTERNS_PRIVATE_TERMS", unset = "")
  if (!nzchar(f)) f <- testthat::test_path("private_terms.txt")
  skip_if_not(file.exists(f), "no private term list (CURVERPATTERNS_PRIVATE_TERMS or tests/testthat/private_terms.txt)")
  terms <- trimws(readLines(f, warn = FALSE, encoding = "UTF-8"))
  terms <- terms[nzchar(terms) & !startsWith(terms, "#")]
  expect_gt(length(terms), 0L)
  files <- c(cards_txt(), lit_txt(), source_txt())
  for (t in terms)
    expect_identical(hits(files, paste0("\\b", gsub("([.|()\\^{}+$*?]|\\[|\\])", "\\\\\\1", t), "\\b")), character(0), info = "a private term was found")
})
