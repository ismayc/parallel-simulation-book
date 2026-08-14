library(parallel)
library(dqrng)
library(matrixStats)
library(bench)


SEED <- 1234
N <- 100
N_REPS <- 1000000
THETA <- 5
CORE_COUNTS <- 1:8
REPEATS <- 10
WARMUP <- 1


pi_worker_benchmark <- function(n, set_up, theta = NULL) {
  n_reps <- set_up$n_reps
  dqset.seed(set_up$seed, set_up$stream)

  x <- matrix(
    dqrunif(n * n_reps, min = -1, max = 1),
    nrow = n,
    ncol = n_reps
  )
  y <- matrix(
    dqrunif(n * n_reps, min = -1, max = 1),
    nrow = n,
    ncol = n_reps
  )

  4 * colMeans(x^2 + y^2 <= 1)
}


cauchy_worker_benchmark <- function(n, set_up, theta) {
  n_reps <- set_up$n_reps
  dqset.seed(set_up$seed, set_up$stream)

  U <- matrix(
    dqrunif(n * n_reps),
    nrow = n,
    ncol = n_reps
  )
  X <- theta * tan(pi * (U - 0.5))
  Q <- matrixStats::colQuantiles(
    X,
    probs = c(0.25, 0.75),
    type = 7
  )

  0.5 * (Q[, 2] - Q[, 1])
}


parallel_simulation <- function(
    case, seed, n, n_reps, n_cores, theta = NULL) {
  set.seed(seed)

  base_reps <- n_reps %/% n_cores
  remainder <- n_reps %% n_cores
  reps <- rep(base_reps, n_cores)
  if (remainder > 0) {
    reps[seq_len(remainder)] <- reps[seq_len(remainder)] + 1
  }

  seed_list <- generateSeedVectors(n_cores)
  stream_list <- generateSeedVectors(n_cores)
  set_up <- lapply(seq_len(n_cores), function(i) {
    list(
      n_reps = reps[i],
      seed = seed_list[[i]],
      stream = stream_list[[i]]
    )
  })

  worker <- switch(
    case,
    pi = pi_worker_benchmark,
    cauchy = cauchy_worker_benchmark,
    stop("Unknown benchmark case: ", case)
  )

  cl <- makeCluster(n_cores)
  on.exit(stopCluster(cl), add = TRUE)

  clusterExport(
    cl,
    c("worker", "n", "theta"),
    envir = environment()
  )
  clusterEvalQ(cl, library(dqrng))
  clusterEvalQ(cl, dqRNGkind("pcg64"))

  parLapply(cl, set_up, function(worker_setup) {
    worker(n, worker_setup, theta)
  })
}


run_case <- function(case, n_cores) {
  parallel_simulation(
    case = case,
    seed = SEED,
    n = N,
    n_reps = N_REPS,
    n_cores = n_cores,
    theta = if (case == "cauchy") THETA else NULL
  )
}


benchmark_case <- function(case) {
  raw_results <- vector("list", length(CORE_COUNTS) * REPEATS)
  summary_results <- vector("list", length(CORE_COUNTS))
  raw_index <- 1

  for (core_index in seq_along(CORE_COUNTS)) {
    n_cores <- CORE_COUNTS[core_index]
    cat("\n", case, ": benchmarking ", n_cores, " core(s)\n", sep = "")

    for (i in seq_len(WARMUP)) {
      invisible(run_case(case, n_cores))
    }

    last_result <- NULL

    bm <- bench::mark(
      {
        last_result <- run_case(case, n_cores)
      },
      iterations = REPEATS,
      check = FALSE,
      memory = FALSE,
      filter_gc = FALSE
    )

    # Individual execution times, converted to seconds
    elapsed <- as.numeric(
      bm$time[[1]],
      units = "secs"
    )

    for (run in seq_len(REPEATS)) {
      cat(
        "  run ", sprintf("%2d", run), ": ",
        sprintf("%.6f", elapsed[run]), " seconds\n",
        sep = ""
      )

      raw_results[[raw_index]] <- data.frame(
        case = case,
        cores = n_cores,
        run = run,
        elapsed_seconds = elapsed[run]
      )
      raw_index <- raw_index + 1
    }

    estimates <- unlist(last_result, use.names = FALSE)
    summary_results[[core_index]] <- data.frame(
      case = case,
      cores = n_cores,
      median_seconds = median(elapsed),
      iqr_seconds = IQR(elapsed, type = 7),
      minimum_seconds = min(elapsed),
      maximum_seconds = max(elapsed),
      mean_estimate = mean(estimates)
    )
  }

  summary_results <- do.call(rbind, summary_results)
  serial_time <- summary_results$median_seconds[1]
  summary_results$speedup <- serial_time / summary_results$median_seconds
  summary_results$efficiency <- summary_results$speedup / summary_results$cores

  list(
    raw = do.call(rbind, raw_results),
    summary = summary_results
  )
}


write_environment <- function(path) {
  info <- c(
    paste("Platform:", R.version$platform),
    paste("Operating system:", Sys.info()[["sysname"]], Sys.info()[["release"]]),
    paste("Machine:", Sys.info()[["machine"]]),
    paste("R:", R.version.string),
    paste("dqrng:", as.character(packageVersion("dqrng"))),
    paste("matrixStats:", as.character(packageVersion("matrixStats"))),
    paste("bench:", as.character(packageVersion("bench"))),
    paste("Sample size:", N),
    paste("Replications per run:", N_REPS),
    paste("Cauchy scale parameter:", THETA),
    paste("Timed runs per core count:", REPEATS),
    paste("Warm-up runs per core count:", WARMUP)
  )
  writeLines(info, path)
}


main <- function() {
  timestamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
  output_dir <- paste0("benchmark_results_R_", timestamp)
  dir.create(output_dir)

  all_raw <- list()
  all_summary <- list()

  for (case in c("pi", "cauchy")) {
    result <- benchmark_case(case)
    all_raw[[case]] <- result$raw
    all_summary[[case]] <- result$summary
  }

  raw <- do.call(rbind, all_raw)
  summary <- do.call(rbind, all_summary)
  rownames(raw) <- NULL
  rownames(summary) <- NULL

  write.csv(
    raw,
    file.path(output_dir, "raw_timings.csv"),
    row.names = FALSE
  )
  write.csv(
    summary,
    file.path(output_dir, "summary.csv"),
    row.names = FALSE
  )
  write_environment(file.path(output_dir, "environment.txt"))

  cat("\nFinal results\n")
  print(summary[, c(
    "case", "cores", "median_seconds", "iqr_seconds",
    "speedup", "mean_estimate"
  )], row.names = FALSE)
  cat("\nWrote results to ", output_dir, "\n", sep = "")
}


main()
