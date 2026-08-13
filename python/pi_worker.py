def worker(rg, n, n_reps, param_tuple):
    x = 2 * rg.random((n, n_reps)) - 1
    y = 2 * rg.random((n, n_reps)) - 1

    inside = x*x + y*y <= 1
    pi_hat = 4 * inside.mean(axis=0)

    return pi_hat
