# =============================================================================
# test-cards-docs.R
# -----------------------------------------------------------------------------
# The pattern help topics (inst/topics/patterns) are generated from the 19 cards
# (inst/cards) by cards_docs_build(). These tests check that the committed topics are
# exactly what a fresh run produces (drift), that every card has a topic whose title is
# the card's title, that every reference and see_also id resolves, that the literature
# notes shipped are exactly the ones the cards cite, and that every finding of
# finding_map.yaml that names a card names an existing one. Moved from I-SPI, where the
# topics were resolved against the app's help registry; here they resolve against the
# package's own topics, and the few topics the application owns are listed below.
# =============================================================================

# Line endings: a checkout on Windows may turn LF into CRLF, so carriage returns are
# removed before the files are compared; everything else is compared byte for byte.
read_bytes <- function(f) { b <- readBin(f, "raw", file.info(f)$size); b[b != as.raw(13L)] }

CARD_DIR  <- .pe_card_dir()
TOPIC_DIR <- system.file("topics", "patterns", package = "curveRpatterns")
LIT_DIR   <- system.file("topics", "literature", package = "curveRpatterns")
cards <- cd_read_cards(CARD_DIR)

# Topics of the I-SPI application that the cards and the literature notes link to. They are not
# shipped here (the glossary and the weak-standard guide belong to the application, and so do
# the literature notes no card cites); a link to one of them is resolved by the application.
APP_TOPICS <- c("data.results.weak_standard", "data.results.weak_standard.literature",
                "data.results.weak_standard.lit.ifcc_part2_2018",
                "glossary.auto_mask", "glossary.blank_wells", "glossary.hook_effect",
                "glossary.hook_unresolved", "glossary.loq_gating", "glossary.low_end_outlier",
                "glossary.model_forms", "glossary.weak_standard")

# the front matter of a topic file as a list
topic <- function(f) {
  x <- readLines(f, warn = FALSE, encoding = "UTF-8")
  end <- which(x == "---")[2]
  fm <- yaml::yaml.load(paste(x[2:(end - 1L)], collapse = "\n"))
  fm$body <- paste(x[(end + 1L):length(x)], collapse = "\n")
  fm
}
topics <- lapply(list.files(TOPIC_DIR, pattern = "[.]md$", full.names = TRUE), topic)
names(topics) <- vapply(topics, function(t) t$id, "")
lits <- lapply(list.files(LIT_DIR, pattern = "[.]md$", full.names = TRUE), topic)
names(lits) <- vapply(lits, function(t) t$id, "")

fresh <- local({
  tmp <- tempfile("cards_docs_"); dir.create(tmp)
  list(dir = tmp, files = cards_docs_build(CARD_DIR, tmp))
})

test_that("the generator writes 19 topics and the index", {
  expect_length(fresh$files, 20L)
  expect_true(all(file.exists(file.path(fresh$dir, fresh$files))))
  expect_true("index.md" %in% fresh$files)
})

test_that("drift: the committed topics are identical to a fresh run", {
  for (f in fresh$files) {
    committed <- file.path(TOPIC_DIR, f)
    expect_true(file.exists(committed), info = paste("missing:", f))
    if (file.exists(committed))
      expect_identical(read_bytes(committed), read_bytes(file.path(fresh$dir, f)),
                       info = paste("out of date, run cards_docs_build():", f))
  }
  expect_equal(sort(list.files(TOPIC_DIR)), sort(fresh$files))
})

test_that("every generated file carries the generated-file header", {
  for (f in fresh$files) {
    txt <- readLines(file.path(TOPIC_DIR, f), warn = FALSE, n = 3L, encoding = "UTF-8")
    expect_true(any(grepl("Generated from inst/cards by curveRpatterns::cards_docs_build(); do not edit", txt, fixed = TRUE)), info = f)
  }
})

test_that("every card has a topic patterns.<id> whose title is the card's title", {
  for (id in names(cards)) {
    e <- topics[[paste0("patterns.", id)]]
    expect_false(is.null(e), info = id)
    expect_identical(e$title, cards[[id]]$title, info = id)
    expect_identical(e$category, "conceptual")
    expect_identical(e$audience, "user")
    expect_true(nzchar(e$body))
  }
  expect_false(is.null(topics[["patterns.index"]]))
  expect_length(topics, 20L)
})

test_that("every see_also id resolves: to a topic of the package or to a declared application topic", {
  shipped <- c(names(topics), names(lits))
  for (t in c(topics, lits)) for (s in t$see_also)
    expect_true(s %in% c(shipped, APP_TOPICS), info = sprintf("%s -> %s", t$id, s))
  used_app <- intersect(APP_TOPICS, unique(unlist(lapply(c(topics, lits), function(t) t$see_also))))
  # nothing stale in the application list: every entry is linked from a topic or a card
  card_ids <- unique(unlist(lapply(cards, function(cd) cd_help_ids(cd))))
  expect_setequal(APP_TOPICS, union(used_app, intersect(card_ids, APP_TOPICS)))
})

test_that("every help_id a card cites is a literature note shipped here or a declared application topic", {
  for (id in names(cards)) for (h in cd_help_ids(cards[[id]]))
    expect_true(h %in% c(names(lits), APP_TOPICS), info = sprintf("%s -> %s", id, h))
})

test_that("the literature notes shipped are exactly the ones the cards cite", {
  cited <- unique(unlist(lapply(cards, cd_help_ids)))
  cited_lit <- cited[grepl("[.]lit[.]", cited)]
  expect_gt(length(cited_lit), 0L)
  expect_setequal(names(lits), cited_lit)       # a card citing an unshipped note, or a note nobody cites, fails here
  for (t in lits) {
    expect_true(nzchar(t$title), info = t$id)
    expect_true(nzchar(t$body), info = t$id)
    expect_identical(t$id, sub("[.]md$", "", basename(list.files(LIT_DIR, pattern = "[.]md$", full.names = TRUE)[match(t$id, names(lits))])), info = t$id)
  }
})

test_that("the text of a card is copied into its topic and the reference document", {
  doc <- paste(cd_reference_doc(cards), collapse = "\n")
  for (id in names(cards)) {
    cd <- cards[[id]]
    brief <- .cd_one(cd$rows$in_brief)
    expect_true(grepl(brief, topics[[paste0("patterns.", id)]]$body, fixed = TRUE), info = id)
    expect_true(grepl(brief, doc, fixed = TRUE), info = id)
    expect_true(grepl(sprintf("### %s. %s", id, cd$title), doc, fixed = TRUE), info = id)
    for (t in cd$detector$thresholds)
      expect_true(grepl(.cd_one(t$source), topics[[paste0("patterns.", id)]]$body, fixed = TRUE), info = paste(id, t$name))
  }
  # the index lists all 19 with the one-line In brief, grouped by end
  idx <- topics[["patterns.index"]]$body
  expect_true(regexpr("Upper end of the curve", idx) < regexpr("Lower end of the curve", idx))
  for (id in names(cards)) expect_true(grepl(sprintf("[[patterns.%s|", id), idx, fixed = TRUE), info = id)
  expect_false(grepl("[[", doc, fixed = TRUE))   # links are plain text in the document
})

test_that("every finding of finding_map.yaml that names a card names an existing card", {
  fm <- yaml::read_yaml(file.path(CARD_DIR, "finding_map.yaml"))$findings
  used <- unique(unlist(lapply(fm, function(f) as.character(unlist(f$cards)))))
  expect_gt(length(used), 0L)
  expect_true(all(used %in% names(cards)), info = paste(setdiff(used, names(cards)), collapse = ", "))
  for (f in fm) if (!length(f$cards)) expect_true(nzchar(.cd_one(f$reason)), info = f$id)
})
