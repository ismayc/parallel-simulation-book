sim_template_serial <- function(seed, n, n_reps, ...){
  source("regression_worker.R")
  #set the seed for R's random number generator
  set.seed(seed)
  #check that dqrng is installed
  
  if(!require("dqrng")) {
    install.packages("dqrng")
  }
  
  #set up the rng
  library(dqrng)
  dqRNGkind("pcg64")
  
  sv_list <- generateSeedVectors(1)
  stream_list <- generateSeedVectors(1)

  set_up <- vector("list")
  
  set_up <- list(
    n_reps = n_reps,
    stream = stream_list[[1]],
    seed = sv_list[[1]]
  )

  worker(n, set_up, ...)
}