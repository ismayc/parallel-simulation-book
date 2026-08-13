import numpy as np

def worker(rg, n, n_reps, param_tuple):
    theta = param_tuple[0]

    U = rg.random((n, n_reps))
    X = theta * np.tan(np.pi * (U - 0.5))

    Q = np.quantile(X, [0.25, 0.75], axis=0)
    theta_hat = (Q[1] - Q[0]) / 2

    return theta_hat
