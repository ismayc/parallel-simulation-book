import time
import numpy as np

from cauchy_gpu_worker import worker


seed = 1234
n = 100
n_reps = 1_000_000
theta = 5
n_runs = 10

# Untimed warm-up
worker(seed, n, n_reps, theta)

elapsed = []

for run in range(n_runs):

    start = time.perf_counter()

    worker(
        seed + run + 1,
        n,
        n_reps,
        theta
    )

    elapsed.append(time.perf_counter() - start)

q1, q3 = np.quantile(elapsed, [0.25, 0.75])

print("Median time:", np.median(elapsed))
print("IQR:", q3 - q1)
