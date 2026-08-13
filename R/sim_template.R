sim_template <- function(seed, n, n_reps, n_cores, ...){
  # import the worker program
  source("sim_worker.R")
  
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
  
  # send information to the cores
  clusterExport(cl, c("worker", "n"), envir = environment())
  clusterEvalQ(cl, library(dqrng))
  clusterEvalQ(cl, dqRNGkind("pcg64"))
  
  # apply worker to the set_up list elements
  result <- parLapply(cl, set_up, function(worker_setup) {
    worker(n, worker_setup, ...)
     }
  )
  
  # return output
  result
}
