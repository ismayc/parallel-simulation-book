from epidemic_driver import epidemic_driver
import numpy as np
import matplotlib.pyplot as plt

def plot_epidemic(history, f_name = None):

    # convert list to array 
    history = np.array(history)

    if history.ndim == 3:
        history = np.vstack(history)

    days = np.arange(history.shape[1])

    for i in range(history.shape[0]):
        plt.plot(days, history[i, :], alpha=0.2)

    plt.xlabel("Day")
    plt.ylabel("Infected")
    plt.title("Epidemic trajectories")

    plt.savefig(f_name, dpi=300)

    plt.show()



if __name__ == "__main__":


    town = 3  # process to plot
    out = epidemic_driver(
        1234, #seed
        30,   # days
        30,   # n_reps
        4,    # n_cores
        1000, # pop_size
        20,   # initial_infected
        0.05, # death_prob
        5,    # contacts_per_day
        3,    # recovery_days
        10,   #n_migrants
        0.05, 0.15, 0.25, 0.30 #infection_prob
    )

    plot_epidemic(out[town], "epidemic_plot.png")
