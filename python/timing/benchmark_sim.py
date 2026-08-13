from time import perf_counter
import statistics
import numpy as np


def benchmark(func, repeats=10, warmup=1):
    """
    Benchmark a function that takes no arguments.

    Parameters
    ----------
    func : callable
        Function containing the complete simulation call.
    repeats : int
        Number of measured runs.
    warmup : int
        Number of unmeasured warm-up runs.

    Returns
    -------
    dict
        Summary statistics and all measured elapsed times.
    """

    # Warm-up runs are not included in the results.
    for _ in range(warmup):
        func()

    times = []

    for _ in range(repeats):
        start = perf_counter()
        func()
        elapsed = perf_counter() - start
        times.append(elapsed)

    return {
        "median": statistics.median(times),
        "mean": statistics.mean(times),
        "stdev": statistics.stdev(times) if repeats > 1 else 0.0,
        "minimum": min(times),
        "maximum": max(times),
        "q1": float(np.percentile(times, 25)),
        "q3": float(np.percentile(times, 75)),
        "times": times
    }

def benchmark_cores(run_simulation, core_counts, repeats=10, warmup=1):
    """
    Benchmark a simulation over several core counts.

    Parameters
    ----------
    run_simulation : callable
        A function accepting n_cores as its only argument.
    core_counts : iterable
        Core counts to benchmark.
    repeats : int
        Number of measured runs at each core count.
    warmup : int
        Number of warm-up runs at each core count.

    Returns
    -------
    list of dict
        Benchmark summaries, including median speed-up.
    """

    results = []

    for n_cores in core_counts:

        summary = benchmark(
            lambda: run_simulation(n_cores),
            repeats=repeats,
            warmup=warmup
        )

        summary["n_cores"] = n_cores
        results.append(summary)

    serial_time = results[0]["median"]

    for result in results:
        result["speedup"] = serial_time / result["median"]
        result["efficiency"] = (
            result["speedup"] / result["n_cores"]
        )

    return results
