#!/usr/bin/env Rscript
.this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
.here <- if (!is.na(.this) && .this != "-" &&
             file.exists(file.path(dirname(.this), "stage_lib.R"))) dirname(.this) else {
  cand <- c(Sys.getenv("STAGES_DIR", ""), getwd(), file.path(getwd(), "stages"))
  cand <- cand[nzchar(cand)]
  hit  <- cand[file.exists(file.path(cand, "stage_lib.R"))]
  if (!length(hit)) stop("cannot locate stages/stage_lib.R - set STAGES_DIR", call. = FALSE)
  hit[1]
}
.here <- normalizePath(.here, winslash = "/", mustWork = TRUE)
source(file.path(.here, "stage_lib.R"))

A <- commandArgs(trailingOnly = TRUE)
FAM <- "ppk"; NSIM <- ""
if ("--family" %in% A) { i <- which(A == "--family"); FAM <- A[i + 1]; A <- A[-c(i, i + 1)] }
if ("--nsim"   %in% A) { i <- which(A == "--nsim");   NSIM <- A[i + 1]; A <- A[-c(i, i + 1)] }
pmx_start(A[1], "s3")   # 03_word/ (or the flat folder when PMX_LAYOUT=flat)
FAM <- sub("_data\\.csv$", "", FAM)

WR <- normalizePath(file.path(.here, ".."))
stage_require("s3",c("s2","s4"))
cat("=== S3 figures:", FAM, "in", getwd(), "===\n")
stage_invalidate(c("s3","s5"))

FIGDIR <- gpath("word", "figure")
TBLDIR <- gpath("word", "table")
if (!dir.exists("figure")) dir.create("figure")
html     <- abs_root(pmx_fit_report_file(FAM,"html"))
if(!file.exists(html)) stop("S3: generate the HTML report before extracting Word assets")
status <- system2("Rscript", c(shQuote(file.path(WR,"extract_figures.R")),
  shQuote(html),"--out",shQuote(abs_root(FIGDIR))))
if(status!=0) stop("S3: figure extraction failed")

if (file.exists(html)) {
  if (!dir.exists("table")) dir.create("table")
  st <- system2("Rscript", c(shQuote(file.path(WR, "extract_tables.R")),
                             shQuote(html), "--out", shQuote(abs_root(TBLDIR))))
  if (st != 0) stop("S3: table extraction failed; stale tables must not enter Word")
}

if (!dir.exists("table")) dir.create("table")
for (f in c("_scm_summary.csv", "_scm_runrecord.csv")) {
  src <- abs_root(gpath("html", "table", f))
  if (file.exists(src)) file.copy(src, file.path("table", f), overwrite = TRUE)
  else { dst <- file.path("table",f); if(file.exists(dst)) unlink(dst); message("Optional SCM table omitted: ",f) }
}

outs <- stage_outputs("s3", FAM)
if(!file.exists(abs_root(gpath("word","figure","_html_figures.csv"))) ||
   !file.exists(abs_root(gpath("word","table","_html_tables.csv"))))
  stop("S3 requires current figure/table manifests from its extraction route")
cat("figures:", length(grep("\\.png$", outs, value = TRUE)), "\n")
stage_close("s3", inputs = stage_inputs("s3", FAM), outputs = outs,
            note = "Assets extracted from the current HTML report")
