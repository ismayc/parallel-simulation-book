worker <- function(n, set_up, ...) {
  
  # unbundle the simulation parameters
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
  
  # unpack the model parameters
  param_list <- list(...)
  theta  <- param_list[[1]]
  sigma  <- param_list[[2]]
  beta_1 <- param_list[[3]]
  beta_2 <- param_list[[4]]
  B      <- param_list[[5]]
  
  # generate normal errors with replications in columns
  epsilon <- matrix(
    sigma * dqrnorm(n * n_reps),
    nrow = n,
    ncol = n_reps
  )
  
  # independent variable
  t <- (1:n) / n
  
  # error sum-of-squares function
  SSE <- function(theta, y, t) {
    
    X <- cbind(
      t * (t <= theta),
      t * (t > theta)
    )
    
    reg_fit <- lm.fit(X, y)
    
    sum(reg_fit$residuals^2)
  }
  
  # carry out the simulation one replication at a time
  result <- apply(
    epsilon,
    MARGIN = 2,
    FUN = function(error) {
      
      # create the response data
      y <- beta_1 * t * (t <= theta) +
        beta_2 * t * (t > theta) +
        error
      
      # search for a starting value
      trial_values <- dqrunif(100)
      
      theta_start <- trial_values[
        which.min(
          sapply(
            trial_values,
            SSE,
            t = t,
            y = y
          )
        )
      ]
      
      # estimate the breakpoint
      theta_hat <- optim(
        theta_start,
        SSE,
        y = y,
        t = t,
        method = "Brent",
        lower = 0,
        upper = 1
      )$par
      
      # obtain residuals and fitted values
      X_hat <- cbind(
        t*(t <= theta_hat),
        t * (t > theta_hat)
      )
      
      reg_fit <- lm.fit(X_hat, y)
      
      e   <- reg_fit$residuals
      fit <- reg_fit$fitted.values
      
      # collect the bootstrap estimates
      theta_hat_star <- numeric(B)
      
      for (b in seq_len(B)) {
        
        # construct bootstrap data
        y_star <- fit + dqsample(
          e,
          n,
          replace = TRUE
        )
        
        # search for a starting value
        trial_values <- dqrunif(100)
        
        theta_start <- trial_values[
          which.min(
            sapply(
              trial_values,
              SSE,
              t = t,
              y = y_star
            )
          )
        ]
        
        # bootstrap estimate
        theta_hat_star[b] <- optim(
          theta_start,
          SSE,
          y = y_star,
          t = t,
          method = "Brent",
          lower = 0,
          upper = 1
        )$par
      }
      
      # estimate and bootstrap confidence interval
      c(
        theta_hat = theta_hat,
        lower = quantile(
          theta_hat_star,
          0.025,
          type = 1,
          names = FALSE
        ),
        upper = quantile(
          theta_hat_star,
          0.975,
          type = 1,
          names = FALSE
        )
      )
    }
  )
  
  result
}