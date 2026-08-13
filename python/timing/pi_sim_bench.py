from pi_driver import pi_driver
from benchmark_sim import benchmark_cores


def run_pi(n_cores):
    return pi_driver(
        seed=1234,
        n=100,
        n_reps=1_000_000,
        n_cores=n_cores
    )


if __name__ == "__main__":

    results = benchmark_cores(
        run_simulation=run_pi,
        core_counts = [1, 2, 3, 4, 5, 6, 7, 8],
        repeats=7,
        warmup=1
    )

    print(
        f"{'cores':>5} "
        f"{'median':>10} "
        f"{'IQR':>10} "
        f"{'speed-up':>10} "
        f"{'efficiency':>11}"
    )

    for result in results:

        iqr = result["q3"] - result["q1"]

        print(
            f"{result['n_cores']:5d} "
            f"{result['median']:10.3f} "
            f"{iqr:10.3f} "
            f"{result['speedup']:10.3f} "
            f"{result['efficiency']:11.3f}"
        )
