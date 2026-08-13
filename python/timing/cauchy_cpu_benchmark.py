import csv
import platform
import statistics
import sys
from multiprocessing import Pool, freeze_support
from time import perf_counter

import numpy as np
from numpy.random import SeedSequence, default_rng


SEED = 1234
N = 100
N_REPS = 1_000_000
THETA = 5.0
CORE_COUNTS = range(1, 9)
REPEATS = 10
WARMUP = 1


def worker(rg, n, n_reps, param_tuple):
    """Return Cauchy scale estimates for one process's replications."""
    theta = param_tuple[0]

    u = rg.random((n, n_reps))
    x = theta * np.tan(np.pi * (u - 0.5))

    q = np.quantile(x, [0.25, 0.75], axis=0)
    return (q[1] - q[0]) / 2


def sim_template(seed, n, n_reps, n_cores, *args):
    """Distribute the simulation across n_cores worker processes."""
    seed_sequence = SeedSequence(seed)
    child_seeds = seed_sequence.spawn(n_cores)
    generators = [default_rng(child_seed) for child_seed in child_seeds]

    base_reps = n_reps // n_cores
    remainder = n_reps % n_cores
    reps = [base_reps] * n_cores

    for i in range(remainder):
        reps[i] += 1

    set_up = [
        (generators[i], n, reps[i], args)
        for i in range(n_cores)
    ]

    with Pool(processes=n_cores) as pool:
        return pool.starmap(worker, set_up)


def run_cauchy(n_cores):
    """Run the complete Cauchy simulation for one core count."""
    return sim_template(
        SEED,
        N,
        N_REPS,
        n_cores,
        THETA,
    )


def benchmark_core_count(n_cores):
    """Warm up and then time one selected core count."""
    for _ in range(WARMUP):
        run_cauchy(n_cores)

    times = []
    last_result = None

    for run in range(1, REPEATS + 1):
        start = perf_counter()
        last_result = run_cauchy(n_cores)
        elapsed = perf_counter() - start
        times.append(elapsed)
        print(
            f"Cores {n_cores}, run {run:2d}: "
            f"{elapsed:.6f} seconds"
        )

    estimates = np.concatenate(last_result)
    q1, q3 = np.quantile(times, [0.25, 0.75])

    return {
        "n_cores": n_cores,
        "median": statistics.median(times),
        "iqr": float(q3 - q1),
        "minimum": min(times),
        "maximum": max(times),
        "mean_estimate": float(estimates.mean()),
        "times": times,
    }


def write_results(results):
    serial_time = results[0]["median"]

    with open(
        "cpu_results.csv",
        "w",
        newline="",
        encoding="utf-8",
    ) as output:
        writer = csv.writer(output)
        writer.writerow(["n_cores", "run", "elapsed_seconds"])
        for result in results:
            for run, elapsed in enumerate(result["times"], start=1):
                writer.writerow([result["n_cores"], run, elapsed])

    with open(
        "cpu_summary.csv",
        "w",
        newline="",
        encoding="utf-8",
    ) as output:
        fields = [
            "n_cores",
            "median_seconds",
            "iqr_seconds",
            "speedup",
            "efficiency",
            "minimum_seconds",
            "maximum_seconds",
            "mean_estimate",
        ]
        writer = csv.DictWriter(output, fieldnames=fields)
        writer.writeheader()

        for result in results:
            speedup = serial_time / result["median"]
            writer.writerow(
                {
                    "n_cores": result["n_cores"],
                    "median_seconds": result["median"],
                    "iqr_seconds": result["iqr"],
                    "speedup": speedup,
                    "efficiency": speedup / result["n_cores"],
                    "minimum_seconds": result["minimum"],
                    "maximum_seconds": result["maximum"],
                    "mean_estimate": result["mean_estimate"],
                }
            )

    with open("cpu_environment.txt", "w", encoding="utf-8") as output:
        output.write(f"Platform: {platform.platform()}\n")
        output.write(f"Processor: {platform.processor()}\n")
        output.write(f"Python: {sys.version.split()[0]}\n")
        output.write(f"NumPy: {np.__version__}\n")
        output.write(f"Sample size: {N}\n")
        output.write(f"Replications per run: {N_REPS}\n")
        output.write(f"Scale parameter: {THETA}\n")
        output.write(f"Timed runs per core count: {REPEATS}\n")
        output.write(f"Warm-up runs per core count: {WARMUP}\n")


def main():
    results = []

    for n_cores in CORE_COUNTS:
        print()
        print(f"Benchmarking {n_cores} core(s)")
        result = benchmark_core_count(n_cores)
        results.append(result)

        if len(results) == 1:
            speedup = 1.0
        else:
            speedup = results[0]["median"] / result["median"]

        print(
            f"Summary: median={result['median']:.6f}, "
            f"IQR={result['iqr']:.6f}, "
            f"speedup={speedup:.3f}, "
            f"mean estimate={result['mean_estimate']:.6f}"
        )

    write_results(results)

    print()
    print("Final results")
    print("cores  median     IQR        speedup")
    serial_time = results[0]["median"]
    for result in results:
        speedup = serial_time / result["median"]
        print(
            f"{result['n_cores']:5d}  "
            f"{result['median']:9.6f}  "
            f"{result['iqr']:9.6f}  "
            f"{speedup:7.3f}"
        )

    print()
    print(
        "Wrote cpu_results.csv, cpu_summary.csv, "
        "and cpu_environment.txt"
    )


if __name__ == "__main__":
    freeze_support()
    main()
