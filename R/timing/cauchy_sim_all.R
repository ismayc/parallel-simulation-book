library(parallel)
library(dqrng)
library(bench)


#----------------------------------------------------------
# Worker
#----------------------------------------------------------

worker <- function(n, set_up) {
  
  # unpack the parameters
  n_reps  <- set_up$n_reps
  stream_1 <- set_up$stream[[1]]
  stream_2 <- set_up$stream[[2]]
  seed_1   <- set_up$seed[[1]]
  seed_2   <- set_up$seed[[2]]
  
  # set the seed and stream
  dqset.seed(
    c(seed_1, seed_2),
    c(stream_1, stream_2)
  )
  
  # generate Cauchy samples with replications in columns
  x <- matrix(
    qcauchy(dqrunif(n * n_reps)),
    nrow = n,
    ncol = n_reps
  )
  

  # estimate the Cauchy scale
  scale_hat <- apply(
    x,
    2,
    IQR
  ) / 2  
  scale_hat
}


#----------------------------------------------------------
# Driver
#----------------------------------------------------------

cauchy_driver <- function(seed, n, n_reps, n_cores) {
  
  # set the seed used to construct process seeds and streams
  set.seed(seed)
  
  # distribute replications among the processes
  base_reps <- n_reps %/% n_cores
  remainder <- n_reps %% n_cores
  reps <- rep(base_reps, n_cores)
  
  if (remainder > 0) {
    reps[seq_len(remainder)] <-
      reps[seq_len(remainder)] + 1
  }
  
  # construct a seed and stream for each process
  sv_list <- generateSeedVectors(n_cores)
  stream_list <- generateSeedVectors(n_cores)
  
  # bundle the parameters for each process
  set_up <- vector("list", n_cores)
  
  for (i in seq_len(n_cores)) {
    set_up[[i]] <- list(
      n_reps = reps[i],
      stream = stream_list[[i]],
      seed = sv_list[[i]]
    )
  }
  
  # create the cluster
  cl <- makeCluster(n_cores)
  on.exit(stopCluster(cl))
  
  # initialize the workers
  clusterExport(
    cl,
    c("worker", "n"),
    envir = environment()
  )
  
  clusterEvalQ(cl, {
    library(dqrng)
    dqRNGkind("pcg64")
  })
  
  # run the simulation
  result <- parLapply(
    cl,
    set_up,
    function(worker_setup) {
      worker(n, worker_setup)
    }
  )
  
  result
}


#----------------------------------------------------------
# Case to benchmark
#----------------------------------------------------------

run_cauchy <- function(n_cores) {
  
  cauchy_driver(
    seed = 1234,
    n = 100,
    n_reps = 1000000,
    n_cores = n_cores
  )
}


#----------------------------------------------------------
# Benchmarking function
#----------------------------------------------------------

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
  
  results$speedup <-
    results$median[1] / results$median
  
  results
}


#----------------------------------------------------------
# Run the timing experiment
#----------------------------------------------------------

cauchy_results <- benchmark_cores(
  run_case = run_cauchy,
  cores = 1:8,
  n_runs = 10
)

print(cauchy_results)
