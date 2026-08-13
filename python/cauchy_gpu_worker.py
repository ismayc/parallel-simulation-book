import cupy as cp


def worker(seed, n, n_reps, theta=1.0):
    """Return Cauchy scale estimates from n_reps samples of size n."""
    bit_gen = cp.random.Philox4x3210(seed)
    rg = cp.random.default_rng(bit_gen)

    # Generate and transform the samples entirely on the GPU.
    u = rg.random((n, n_reps))
    x = theta * cp.tan(cp.pi * (u - 0.5))

    # Compute both columnwise quartiles in one operation.
    q = cp.quantile(x, [0.25, 0.75], axis=0)
    theta_hat = (q[1] - q[0]) / 2

    # Returning a NumPy array includes the GPU-to-CPU transfer in the run.
    return cp.asnumpy(theta_hat)
