from cauchy_worker import worker
from numpy.random import default_rng, SeedSequence
from multiprocessing import Pool


def sim_template(seed, n, n_reps, n_cores, *args):
    # create a list of random number generators
    ss = SeedSequence(seed)
    child_seeds = ss.spawn(n_cores)
    rg_list = [default_rng(s) for s in child_seeds]
    
    # calculate the number of replications for each core  
    base_reps = n_reps // n_cores
    remainder = n_reps % n_cores
    reps = [base_reps] * n_cores

    # lood balance
    for i in range(remainder):
        reps[i] += 1

    # information to be passed to workers
    set_up = [[0] * 4 for _ in range(n_cores)]
    for i in range(n_cores):
        set_up[i][0] = rg_list[i]
        set_up[i][1] = n
        set_up[i][2] = reps[i]
        set_up[i][3] = args

    with Pool(processes = n_cores) as pool:
        result = pool.starmap(worker, set_up)

    return result

if __name__ == "__main__":
    print("Functions loaded. Call sim_template from the shell.")
