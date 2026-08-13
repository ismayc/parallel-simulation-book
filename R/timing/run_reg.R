run_reg <- function(n_cores) {
  
  reg_driver(
    seed = 1234,
    n = 200,
    n_reps = 500,
    n_cores = n_cores,
    theta = 0.5,
    sigma = 0.1,
    beta_1 = 1,
    beta_2 = 2,
    B = 500
  )
}