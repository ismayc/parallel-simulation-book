run_pi <- function(n_cores) {
  
  pi_driver(
    seed = 1234,
    n = 100,
    n_reps = 1000000,
    n_cores = n_cores
  )
}
