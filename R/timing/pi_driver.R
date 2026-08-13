pi_worker <- function(n, set_up) {
  
  n_reps <- set_up$n_reps
  stream <- set_up$stream
  seed <- set_up$seed
  
  dqset.seed(seed, stream)
  
  x <- matrix(
    dqrunif(n * n_reps, min = -1, max = 1),
    nrow = n
  )
  
  y <- matrix(
    dqrunif(n * n_reps, min = -1, max = 1),
    nrow = n
  )
  
  4 * colMeans(x^2 + y^2 <= 1)
}

pi_driver <- function(seed, n, n_reps, n_cores){
  
  # set the seed for use with R's random number generator  
  set.seed(seed)
  
  # load libraries
  library(parallel)
  library(dqrng)
  
  # replications to be distributed 
  base_reps <- n_reps %/% n_cores
  remainder <- n_reps %% n_cores
  reps <- rep(base_reps, n_cores)
  # load balance
  # Safe when remainder is zero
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
  
  clusterExport(cl, c("pi_worker", "n"), envir = environment())
  clusterEvalQ(cl, library(dqrng))
  clusterEvalQ(cl, dqRNGkind("pcg64"))
  
  # apply worker to the set_up list elements
  result <- parLapply(cl, set_up, function(worker_setup) {
    pi_worker(n, worker_setup)
  })

  
  
  # return output
  result
}
