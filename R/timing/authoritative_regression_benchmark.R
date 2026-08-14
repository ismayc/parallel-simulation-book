library(parallel)
library(dqrng)
library(bench)


SEED <- 1234
N <- 200
N_REPS <- 500
THETA <- 0.5
SIGMA <- 0.25
BETA_1 <- 1
BETA_2 <- 1.5
BOOTSTRAP_REPS <- 500
CORE_COUNTS <- 1
REPEATS <- 10
WARMUP <- 1

DIAGNOSTIC_MODE <-
  "--diagnostic" %in% commandArgs(trailingOnly = TRUE)
ASUS_RESUME_MODE <-
  "--asus-resume" %in% commandArgs(trailingOnly = TRUE)

if (DIAGNOSTIC_MODE) {
  N_REPS <- 4
  BOOTSTRAP_REPS <- 5
  CORE_COUNTS <- 1:2
  REPEATS <- 1
  WARMUP <- 0
} else if (ASUS_RESUME_MODE) {
  REPEATS <- 5
  WARMUP <- 0
}


script_directory <- function() {
  file_argument <- grep(
    "^--file=",
    commandArgs(trailingOnly = FALSE),
    value = TRUE
  )

  if (length(file_argument) == 1) {
    return(dirname(normalizePath(sub("^--file=", "", file_argument))))
  }

  getwd()
}


source(file.path(script_directory(), "..", "regression_worker.R"))


regression_simulation <- function(n_cores) {
  set.seed(SEED)

  base_reps <- N_REPS %/% n_cores
  remainder <- N_REPS %% n_cores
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

  n <- N
  theta <- THETA
  sigma <- SIGMA
  beta_1 <- BETA_1
  beta_2 <- BETA_2
  B <- BOOTSTRAP_REPS

  cl <- makeCluster(n_cores)
  on.exit(stopCluster(cl), add = TRUE)

  clusterExport(
    cl,
    c(
      "worker", "n", "theta", "sigma",
      "beta_1", "beta_2", "B"
    ),
    envir = environment()
  )
  clusterEvalQ(cl, {
    library(dqrng)
    dqRNGkind("pcg64")
  })

  parLapply(cl, set_up, function(worker_setup) {
    worker(
      n,
      worker_setup,
      theta,
      sigma,
      beta_1,
      beta_2,
      B
    )
  })
}


environment_information <- function() {
  c(
    paste("Platform:", R.version$platform),
    paste(
      "Operating system:",
      Sys.info()[["sysname"]],
      Sys.info()[["release"]]
    ),
    paste("Machine:", Sys.info()[["machine"]]),
    paste("Computer name:", Sys.info()[["nodename"]]),
    paste("R:", R.version.string),
    paste("dqrng:", as.character(packageVersion("dqrng"))),
    paste("bench:", as.character(packageVersion("bench"))),
    paste("Diagnostic mode:", DIAGNOSTIC_MODE),
    paste("ASUS resume mode:", ASUS_RESUME_MODE),
    paste("Seed:", SEED),
    paste("Sample size:", N),
    paste("Simulation replications:", N_REPS),
    paste("Change point:", THETA),
    paste("Error standard deviation:", SIGMA),
    paste("Left slope:", BETA_1),
    paste("Right slope:", BETA_2),
    paste("Bootstrap replications:", BOOTSTRAP_REPS),
    paste("Timed runs per process count:", REPEATS),
    paste("Warm-up runs per process count:", WARMUP)
  )
}


write_environment <- function(path) {
  information <- environment_information()

  if (file.exists(path)) {
    existing_information <- readLines(path, warn = FALSE)
    control_pattern <- paste0(
      "^(Diagnostic mode:|ASUS resume mode:|",
      "Timed runs per process count:|",
      "Warm-up runs per process count:)"
    )
    existing_model <- existing_information[
      !grepl(control_pattern, existing_information)
    ]
    current_model <- information[
      !grepl(control_pattern, information)
    ]

    if (!identical(existing_model, current_model)) {
      stop(
        "The existing checkpoint uses a different configuration. ",
        "Rename or remove its results folder before starting a new ",
        "benchmark."
      )
    }
  }

  writeLines(information, path)
}


read_raw_results <- function(path) {
  if (!file.exists(path)) {
    return(data.frame(
      cores = integer(),
      run = integer(),
      elapsed_seconds = numeric(),
      mean_estimate = numeric(),
      coverage = numeric(),
      median_interval_length = numeric()
    ))
  }

  read.csv(path)
}


write_summary <- function(raw_results, path) {
  if (nrow(raw_results) == 0) {
    return(invisible(NULL))
  }

  summaries <- lapply(
    sort(unique(raw_results$cores)),
    function(n_cores) {
      selected <- raw_results[raw_results$cores == n_cores, ]
      data.frame(
        cores = n_cores,
        runs_completed = nrow(selected),
        median_seconds = median(selected$elapsed_seconds),
        iqr_seconds = IQR(selected$elapsed_seconds, type = 7),
        minimum_seconds = min(selected$elapsed_seconds),
        maximum_seconds = max(selected$elapsed_seconds),
        mean_estimate = mean(selected$mean_estimate),
        mean_coverage = mean(selected$coverage),
        median_interval_length = median(
          selected$median_interval_length
        )
      )
    }
  )

  summary <- do.call(rbind, summaries)
  serial_row <- summary[summary$cores == 1, ]

  if (nrow(serial_row) == 1) {
    summary$speedup <-
      serial_row$median_seconds / summary$median_seconds
    summary$efficiency <- summary$speedup / summary$cores
  } else {
    summary$speedup <- NA_real_
    summary$efficiency <- NA_real_
  }

  write.csv(summary, path, row.names = FALSE)
  invisible(summary)
}


summarize_simulation_result <- function(result) {
  estimates <- do.call(cbind, result)

  if (!identical(nrow(estimates), 3L)) {
    stop("Expected three result rows: estimate, lower, and upper")
  }

  data.frame(
    mean_estimate = mean(estimates[1, ]),
    coverage = mean(
      estimates[2, ] <= THETA & THETA <= estimates[3, ]
    ),
    median_interval_length = median(
      estimates[3, ] - estimates[2, ]
    )
  )
}


main <- function() {
  computer_name <- gsub(
    "[^A-Za-z0-9_-]",
    "_",
    Sys.info()[["nodename"]]
  )
  output_dir <- paste0(
    "benchmark_results_regression_R_",
    computer_name,
    if (DIAGNOSTIC_MODE) "_diagnostic" else ""
  )
  dir.create(output_dir, showWarnings = FALSE)

  raw_path <- file.path(output_dir, "raw_timings.csv")
  summary_path <- file.path(output_dir, "summary.csv")
  environment_path <- file.path(output_dir, "environment.txt")

  write_environment(environment_path)
  raw_results <- read_raw_results(raw_path)

  for (n_cores in CORE_COUNTS) {
    completed_runs <- raw_results$run[
      raw_results$cores == n_cores
    ]

    if (length(completed_runs) >= REPEATS) {
      cat("Skipping completed ", n_cores, "-process case\n", sep = "")
      next
    }

    cat("\nBenchmarking ", n_cores, " process(es)\n", sep = "")

    if (length(completed_runs) == 0 && WARMUP > 0) {
      cat("  warm-up\n")
      for (i in seq_len(WARMUP)) {
        invisible(regression_simulation(n_cores))
      }
    }

    for (run in seq_len(REPEATS)) {
      if (run %in% completed_runs) {
        cat("  run ", run, " already complete\n", sep = "")
        next
      }

      # One bench iteration per run so each run still checkpoints
      # to raw_timings.csv and interrupted sessions can resume
      bm <- bench::mark(
        {
          result <- regression_simulation(n_cores)
        },
        iterations = 1,
        check = FALSE,
        memory = FALSE,
        filter_gc = FALSE
      )
      elapsed <- as.numeric(bm$time[[1]], units = "secs")
      diagnostics <- summarize_simulation_result(result)

      new_row <- data.frame(
        cores = n_cores,
        run = run,
        elapsed_seconds = elapsed,
        mean_estimate = diagnostics$mean_estimate,
        coverage = diagnostics$coverage,
        median_interval_length =
          diagnostics$median_interval_length
      )
      raw_results <- rbind(raw_results, new_row)
      raw_results <- raw_results[
        order(raw_results$cores, raw_results$run),
      ]

      write.csv(raw_results, raw_path, row.names = FALSE)
      write_summary(raw_results, summary_path)

      cat(
        "  run ", sprintf("%2d", run), ": ",
        sprintf("%.3f", elapsed), " seconds",
        "; coverage = ", sprintf("%.3f", diagnostics$coverage),
        "\n",
        sep = ""
      )
    }
  }

  final_summary <- write_summary(raw_results, summary_path)
  cat("\nFinal results\n")
  print(final_summary, row.names = FALSE)
  cat("\nWrote results to ", output_dir, "\n", sep = "")
}


main()
