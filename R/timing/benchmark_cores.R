library(bench)

benchmark_cores <- function(run_case,
                            cores = 1:8,
                            n_runs = 10) {
  
  results <- vector("list", length(cores))
  
  for (i in seq_along(cores)) {
    
    n_cores <- cores[i]
    
    cat("Benchmarking", n_cores, "core(s)\n")
    
    bm <- bench::mark(
      run_case(n_cores),
      iterations = n_runs,
      check = FALSE,
      memory = FALSE,
      filter_gc = FALSE
    )
    
    # Individual execution times, converted to seconds
    elapsed <- as.numeric(
      bm$time[[1]],
      units = "secs"
    )
    
    results[[i]] <- data.frame(
      cores = n_cores,
      median = median(elapsed),
      iqr = IQR(elapsed)
    )
  }
  
  results <- do.call(rbind, results)
  
  # Speedup relative to the one-core median
  results$speedup <- results$median[1] / results$median
  
  results
}
