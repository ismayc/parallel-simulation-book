from numpy.random import default_rng, SeedSequence
from multiprocessing import Pool, Manager
from epidemic_worker import worker 

def sim_template(seed, n, n_reps, n_cores, *args):

    ss = SeedSequence(seed)
    child_seeds = ss.spawn(n_cores)

    rg_list = [
        (default_rng(s), i)
        for i, s in enumerate(child_seeds)
    ]

    with Manager() as manager:

        barrier = manager.Barrier(n_cores)

        mailboxes = manager.dict()
        for i in range(n_cores):
            mailboxes[i] = manager.list()

        set_up = []

        for i in range(n_cores):
            set_up.append([
                rg_list[i],
                n,
                n_reps,
                barrier,
                mailboxes,
                args
            ])

        with Pool(processes=n_cores) as pool:
            result = pool.starmap(worker, set_up)

    return result
