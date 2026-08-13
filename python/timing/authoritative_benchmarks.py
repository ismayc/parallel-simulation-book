import csv
import platform
import statistics
import sys
from datetime import datetime
from multiprocessing import Pool, freeze_support
from pathlib import Path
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


def pi_worker(rg, n, n_reps, param_tuple):
    """Return pi estimates for one process's replications."""
    x = 2 * rg.random((n, n_reps)) - 1
    y = 2 * rg.random((n, n_reps)) - 1
    return 4 * (x * x + y * y <= 1).mean(axis=0)


def cauchy_worker(rg, n, n_reps, param_tuple):
    """Return Cauchy scale estimates for one process's replications."""
    theta = param_tuple[0]
    u = rg.random((n, n_reps))
    x = theta * np.tan(np.pi * (u - 0.5))
    q = np.quantile(x, [0.25, 0.75], axis=0)
    return (q[1] - q[0]) / 2


def sim_template(worker, seed, n, n_reps, n_cores, *args):
    """Distribute one complete simulation across worker processes."""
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


def run_case(case, n_cores):
    """Run one complete benchmark case for a selected core count."""
    if case == "pi":
        return sim_template(
            pi_worker, SEED, N, N_REPS, n_cores
        )
    if case == "cauchy":
        return sim_template(
            cauchy_worker, SEED, N, N_REPS, n_cores, THETA
        )
    raise ValueError(f"Unknown benchmark case: {case}")


def benchmark_case(case):
    """Warm up and then benchmark one case over all core counts."""
    raw_results = []
    summary_results = []

    for n_cores in CORE_COUNTS:
        print(f"\n{case}: benchmarking {n_cores} core(s)")

        for _ in range(WARMUP):
            run_case(case, n_cores)

        times = []
        last_result = None

        for run in range(1, REPEATS + 1):
            start = perf_counter()
            last_result = run_case(case, n_cores)
            elapsed = perf_counter() - start
            times.append(elapsed)

            print(f"  run {run:2d}: {elapsed:.6f} seconds")
            raw_results.append(
                {
                    "case": case,
                    "cores": n_cores,
                    "run": run,
                    "elapsed_seconds": elapsed,
                }
            )

        estimates = np.concatenate(last_result)
        q1, q3 = np.quantile(times, [0.25, 0.75])
        summary_results.append(
            {
                "case": case,
                "cores": n_cores,
                "median_seconds": statistics.median(times),
                "iqr_seconds": float(q3 - q1),
                "minimum_seconds": min(times),
                "maximum_seconds": max(times),
                "mean_estimate": float(estimates.mean()),
            }
        )

    serial_time = summary_results[0]["median_seconds"]
    for result in summary_results:
        result["speedup"] = serial_time / result["median_seconds"]
        result["efficiency"] = result["speedup"] / result["cores"]

    return raw_results, summary_results


def write_csv(path, rows, fieldnames):
    with path.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def write_environment(path):
    lines = [
        f"Platform: {platform.platform()}",
        f"Processor: {platform.processor()}",
        f"Machine: {platform.machine()}",
        f"Python: {sys.version.split()[0]}",
        f"NumPy: {np.__version__}",
        f"Sample size: {N}",
        f"Replications per run: {N_REPS}",
        f"Cauchy scale parameter: {THETA}",
        f"Timed runs per core count: {REPEATS}",
        f"Warm-up runs per core count: {WARMUP}",
    ]
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    output_dir = Path(f"benchmark_results_Python_{timestamp}")
    output_dir.mkdir()

    all_raw = []
    all_summary = []

    for case in ("pi", "cauchy"):
        raw, summary = benchmark_case(case)
        all_raw.extend(raw)
        all_summary.extend(summary)

    write_csv(
        output_dir / "raw_timings.csv",
        all_raw,
        ["case", "cores", "run", "elapsed_seconds"],
    )
    write_csv(
        output_dir / "summary.csv",
        all_summary,
        [
            "case",
            "cores",
            "median_seconds",
            "iqr_seconds",
            "speedup",
            "efficiency",
            "minimum_seconds",
            "maximum_seconds",
            "mean_estimate",
        ],
    )
    write_environment(output_dir / "environment.txt")

    print("\nFinal results")
    print("case     cores  median     IQR        speedup  mean estimate")
    for result in all_summary:
        print(
            f"{result['case']:<8} "
            f"{result['cores']:5d}  "
            f"{result['median_seconds']:9.6f}  "
            f"{result['iqr_seconds']:9.6f}  "
            f"{result['speedup']:7.3f}  "
            f"{result['mean_estimate']:.6f}"
        )

    print(f"\nWrote results to {output_dir}")


if __name__ == "__main__":
    freeze_support()
    main()
