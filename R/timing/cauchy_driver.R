run_cauchy <- function(n_cores) {
  
  cauchy_driver(
    seed = 1234,
    n = 100,
    n_reps = 1000000,
    n_cores = n_cores
  )
}


cauchy_worker <- function(n, set_up, ...){

    # unbundle the simulation parameters
  n_reps <- set_up$n_reps
  stream_1 <- set_up$stream[1]
  stream_2 <- set_up$stream[2]
  seed_1 <- set_up$seed[1]
  seed_2 <- set_up$seed[2]
  # unpack the value of the scale parameter
  param_list <- list(...)
  theta <- param_list[[1]]
  
  # set the seed and increment
  dqset.seed(c(seed_1, seed_2), c(stream_1, stream_2)) 
  
  # array of random uniforms 
  U <- matrix(dqrunif(n * n_reps), nrow = n, ncol =  n_reps)
  
  # quantile transformation
  X <- theta * qcauchy(U)
  
  # compute the estimator for each column of X
  
  q <- matrixStats::colQuantiles(
    X,
    probs = c(0.25, 0.75),
    type = 7
  )
  
  theta_hat <- 0.5 * (q[, 2] - q[, 1])
}

cauchy_driver <- function(seed, n, n_reps, n_cores){
  
  # set the seed for use with R's random number generator  
  set.seed(seed)
  
  # load libraries
  library(parallel)
  # make sure dqrng is installed
  if(!require("dqrng")) {
    install.packages("dqrng")
  }
  library(dqrng)
  
  # replications to be distributed 
  base_reps <- n_reps %/% n_cores
  remainder <- n_reps %% n_cores
  reps <- rep(base_reps, n_cores)
  # load balance

  for(i in seq_len(remainder)) reps[i] <- reps[i] + 1
    
  
  # integer seeds and increments for each process
  sv_list <- generateSeedVectors(n_cores)
  stream_list <- generateSeedVectors(n_cores)

  # parameters lists for the simulation experiment
  set_up <- vector("list", n_cores)
  for(i in 1:n_cores){
      set_up[[i]] <- list(
      n_reps = reps[i],
      stream = stream_list[[i]],
      seed = sv_list[[i]]
    )
  }
  
  # create the cluster
  cl <- makeCluster(n_cores)
  on.exit(stopCluster(cl), add = TRUE)
  
  clusterExport(cl, c("cauchy_worker", "n"), envir = environment())
  
  # send information to the cores

  clusterEvalQ(cl, library(dqrng))
  clusterEvalQ(cl, dqRNGkind("pcg64"))
  
  # apply worker to the set_up list elements
  result <- parLapply(cl, set_up, function(worker_setup) {
    cauchy_worker(n, worker_setup, 5)
     }
  )
  
  # return output
  result
}


