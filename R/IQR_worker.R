worker <- function(n, set_up, ...){
  # load the library
  library(matrixStats)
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
  X <- theta * tan(pi*(U - .5) )
  
  # columnwise quartiles
  Q <- matrixStats::colQuantiles(X, probs = c(0.25, 0.75), type = 7)
  
  # scale estimates
  theta_hat <- 0.5 * (Q[, 2] - Q[, 1])
  
  theta_hat
}
