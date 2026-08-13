from sim_template_epidemic import sim_template

def epidemic_driver(seed, days, n_reps, n_cores, pop_size,
                    initial_infected, death_prob, contacts_per_day,
                    recovery_days, n_migrants, *args):

    infection_probs = tuple(args)

    return sim_template(seed, days, n_reps, n_cores, pop_size,
                        initial_infected, death_prob, contacts_per_day,
                        recovery_days, n_migrants, infection_probs)
    
