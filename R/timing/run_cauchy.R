run_cauchy <- function(n_cores) {
  
  cauchy_driver(
    seed = 1234,
    n = 100,
    n_reps = 1000000,
    n_cores = n_cores
  )
}