import numpy as np
import matplotlib.pyplot as plt

from epidemic_driver import epidemic_driver


def plot_epidemic_panels(out, infection_probs, f_name=None):

    # one panel per process, stacked in a single column so each
    # trajectory set gets the full width; shared day and count axes
    fig, axes = plt.subplots(4, 1, figsize=(8, 10),
                             sharex=True, sharey=True)

    for k, ax in enumerate(axes.flat):

        # trajectories for process k as an n_reps x days array
        history = np.array(out[k])

        days = np.arange(history.shape[1])

        for i in range(history.shape[0]):
            ax.plot(days, history[i, :], alpha=0.2)

        ax.set_title(f"Infection probability = {infection_probs[k]:.2f}")
        ax.set_ylabel("Number infected")
        ax.tick_params(labelleft=True)

    # the panels share one x axis, so label it once at the foot
    axes.flat[-1].set_xlabel("Day")

    fig.tight_layout()

    if f_name is not None:
        fig.savefig(f_name, dpi=300, bbox_inches="tight")

    plt.show()


if __name__ == "__main__":

    infection_probs = (0.05, 0.15, 0.25, 0.30)

    # without (n_migrants = 0) and with (n_migrants = 10) migration
    for n_migrants, f_name in [(0, "epidemic_plot_varinfect_0.png"),
                               (10, "epidemic_plot_varinfect_r10.png")]:

        out = epidemic_driver(
            1234, # seed
            30,   # days
            20,   # n_reps
            4,    # n_cores
            1000, # pop_size
            20,   # initial_infected
            0.05, # death_prob
            5,    # contacts_per_day
            3,    # recovery_days
            n_migrants,
            *infection_probs
        )

        plot_epidemic_panels(out, infection_probs, f_name)
