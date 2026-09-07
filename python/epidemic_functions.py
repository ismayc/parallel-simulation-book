def initialize_population(rg, pop_size, initial_infected, death_prob,
                          recovery_days):

    population = [0] * pop_size
    recovery_time = [None] * pop_size
    death_day = [None] * pop_size

    # Randomly choose initial_infected subjects to be infected
    initial_cases = rg.choice(range(pop_size), initial_infected,
                              replace = False)

    # Determine if infected subjects will recover
    for i in initial_cases:
        population[i] = 1

        if rg.random() < death_prob:
            population[i] = 3

            # Randomly choose a death day
            death_day[i] = rg.integers(0, recovery_days + 1)

        else:
            # Randomly choose a recovery day
            recovery_time[i] = rg.integers(1, recovery_days + 1)

    return population, recovery_time, death_day
    
def process_recoveries(population, recovery_time, day):

    for i in range(len(population)):

        if population[i] == 1:

            if day >= recovery_time[i]:

                population[i] = 2
                
                
                
def process_deaths(population, recovery_time, death_day, day):

    i = len(population) - 1

    while i >= 0:

        if population[i] == 3:

            if death_day[i] == day:

                population.pop(i)
                recovery_time.pop(i)
                death_day.pop(i)

        i -= 1
        
        
def select_exposures(rg, population, contacts_per_day):

    infected = [i for i, status in enumerate(population)
                if status == 1]

    exposed = []

    for _ in infected:

        n_contacts = min(contacts_per_day, len(population))

        contacts = rg.choice(range(len(population)), n_contacts,
                             replace = False)

        exposed.extend(contacts)

    return exposed
    
    
def infect_subjects(
    rg, exposed, population, recovery_time,
    death_day, infection_prob, death_prob,
    recovery_days, day):
    for i in exposed:
        if population[i] != 0:
            continue
        if rg.random() >= infection_prob:
            continue
        if rg.random() < death_prob:
            population[i] = 3
            death_day[i] = rg.integers(
                day, day + recovery_days + 1
            )
        else:
            population[i] = 1
            recovery_time[i] = (
                day + rg.integers(1, recovery_days + 1)
            )
            
def migration(rg, population, recovery_time, death_day, n_migrants,
              worker_id, n_cores, barrier, mailboxes):

    if n_migrants == 0:
        return

    n_send = min(n_migrants, len(population))
    dest = (worker_id + 1) % n_cores

    for _ in range(n_send):

        migrant = rg.integers(len(population))

        mailboxes[dest].append([
            population[migrant],
            recovery_time[migrant],
            death_day[migrant]
        ])

        population.pop(migrant)
        recovery_time.pop(migrant)
        death_day.pop(migrant)

    barrier.wait()

    for person in mailboxes[worker_id]:

        population.append(person[0])
        recovery_time.append(person[1])
        death_day.append(person[2])

    # empty the mailbox
    mailboxes[worker_id][:] = []

    barrier.wait()
