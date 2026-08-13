# Verify the R results printed in the book against live computation.
#
# The book prints two kinds of results:
#   (a) outputs recomputed at every build (eval=TRUE chunks, mostly Ch 5);
#   (b) static outputs shown as text (parallel runs, console examples).
# This script re-executes the static R claims and re-checks the key Ch 5
# values, comparing everything to the numbers printed in the book.
#
# Run from the repository root:  Rscript verify/verify.R
# Exits non-zero on any mismatch.

suppressMessages(library(dqrng))

fails <- 0
check <- function(label, got, want) {
  ok <- isTRUE(all.equal(got, want, tolerance = 0))
  cat(sprintf("%-52s %s\n", label, if (ok) "PASS" else "FAIL"))
  if (!ok) {
    cat("  got:  ", paste(format(got), collapse = " "), "\n")
    cat("  want: ", paste(format(want), collapse = " "), "\n")
    fails <<- fails + 1
  }
}

## ---- Chapter 5: replicate the chapter's eval'd chunks in order, then test
## the printed claims (SSE values are shown as static text in the book).
rmd <- readLines("book/05-case-r.Rmd")
starts <- grep("^```\\{r[ ,}]|^```\\{r\\}$", rmd)
ends   <- grep("^```\\s*$", rmd)
env <- new.env()
pdf(NULL)  # figure chunks draw to a null device
for (s in starts) {
  e <- ends[ends > s][1]
  header <- rmd[s]
  if (grepl("eval\\s*=\\s*FALSE", header)) next
  code <- rmd[(s + 1):(e - 1)]
  if (any(grepl("^\\s*B <- 500", code))) break  # stop before the slow bootstrap
  eval(parse(text = code), envir = env)
}
dev.off()

check("Ch5 coefficients + sig_hat (p. 44)",
      round(unname(with(env, c(reg_fit$coefficients, sig_hat))), 7),
      c(1.1406857, 1.5239528, 0.2527598))
check("Ch5 SSE(.5, t, y) = 12.7775",
      round(with(env, SSE(.5, t, y)), 5), 12.7775)
check("Ch5 SSE(0.5008354, t, y) = 12.7775 (same fit)",
      round(with(env, SSE(0.5008354, t, y)), 5), 12.7775)
check("Ch5 optim theta_hat = 0.5008354",
      round(env$theta_hat, 7), 0.5008354)

## ---- Appendix C: generateSeedVectors sequence (static in the book)
set.seed(1234)
check("App C generateSeedVectors #1",
      generateSeedVectors(1)[[1]], c(-1622172679L, -597384213L))
check("App C generateSeedVectors #2 (no reseed)",
      generateSeedVectors(1)[[1]], c(998812292L, -1315992701L))
set.seed(1234)
check("App C generateSeedVectors repeats after set.seed",
      generateSeedVectors(1)[[1]], c(-1622172679L, -597384213L))

## ---- Chapter 3 / Appendix A: parallel runs of sim_template (static in book)
run_sim <- function(worker_file, ...) {
  td <- tempfile("simver"); dir.create(td)
  file.copy("R/sim_template.R", file.path(td, "sim_template.R"))
  file.copy(worker_file, file.path(td, "sim_worker.R"))
  old <- setwd(td); on.exit(setwd(old), add = TRUE)
  source("sim_template.R")
  sim_template(...)
}

pi_out <- run_sim("R/pi_worker.R", 1234, 100, 1000000, 4)
check("Ch3 pi: mean(unlist(sim_template(1234,100,1e6,4)))",
      round(mean(unlist(pi_out)), 6), 3.141554)

cauchy <- run_sim("R/IQR_worker.R", 1234, 100, 20, 4, 5)
check("Ch3 Cauchy sim_template(1234,100,20,4,5)",
      lapply(cauchy, function(v) round(unname(v), 6)),
      list(c(5.929604, 4.991993, 4.470474, 4.336315, 4.306422),
           c(4.626911, 6.108323, 4.542509, 4.707605, 4.394840),
           c(5.243493, 5.121492, 4.692002, 4.361764, 3.357274),
           c(4.280723, 7.402930, 5.367711, 5.099618, 5.264122)))

check("App A lapply(out, round, 3)",
      lapply(cauchy, function(v) round(unname(v), 3)),
      list(c(5.930, 4.992, 4.470, 4.336, 4.306),
           c(4.627, 6.108, 4.543, 4.708, 4.395),
           c(5.243, 5.121, 4.692, 4.362, 3.357),
           c(4.281, 7.403, 5.368, 5.100, 5.264)))

cat(sprintf("\n%d failure(s)\n", fails))
quit(status = if (fails > 0) 1 else 0)
