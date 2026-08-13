def worker(rg_and_id, n, n_reps, barrier, mailboxes, param_tuple):

    import numpy as np
    from epidemic_functions import initialize_population
    from epidemic_functions import process_recoveries
    from epidemic_functions import process_deaths
    from epidemic_functions import select_exposures
    from epidemic_functions import infect_subjects
    from epidemic_functions import migration

    rg, worker_id = rg_and_id

    pop_size          = param_tuple[0]
    initial_infected  = param_tuple[1]
    death_prob        = param_tuple[2]
    contacts_per_day  = param_tuple[3]
    recovery_days     = param_tuple[4]
    n_migrants        = param_tuple[5]
    infection_prob    = param_tuple[6][worker_id]


    days = n
    
    n_cores = len(param_tuple[6])

    I_history = np.zeros((n_reps, days), dtype=int)

    for rep in range(n_reps):

        population, recovery_time, death_day = initialize_population(
                rg, pop_size, initial_infected, death_prob,
                recovery_days)

        for day in range(days):

            process_recoveries(population, recovery_time, day)

            process_deaths(population, recovery_time, death_day,
                           day)

            exposed = select_exposures(rg, population,
                                       contacts_per_day)

            infect_subjects(rg, exposed, population,
                            recovery_time, death_day,
                            infection_prob, death_prob,
                            recovery_days, day)

            migration(rg, population, recovery_time, death_day, n_migrants,
                      worker_id, n_cores, barrier, mailboxes)

            I_history[rep, day] = population.count(1)

    return I_history
