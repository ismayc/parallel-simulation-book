worker <- function(n, set_up) {
  
  # unpack the parameters
  n_reps  <- set_up$n_reps
  stream_1 <- set_up$stream[[1]]
  stream_2 <- set_up$stream[[2]]
  seed_1   <- set_up$seed[[1]]
  seed_2   <- set_up$seed[[2]]
  
  # set the seed and stream
  dqset.seed(c(seed_1, seed_2), c(stream_1, stream_2))
  
  # generate matrices with replications in columns
  x <- matrix(
    dqrunif(n * n_reps, min = -1, max = 1), # uniform on [-1, 1]
    nrow = n,
    ncol = n_reps
  )
  
  y <- matrix(
    dqrunif(n * n_reps, min = -1, max = 1), # uniform on [-1, 1]
    nrow = n,
    ncol = n_reps
  )
  
  # estimate pi for each replication
  pi_hat <- 4 * colMeans(x^2 + y^2 <= 1)
  
  pi_hat
}
