from sim_template_cauchy import sim_template

def cauchy_driver(seed, n, n_reps, n_cores):
    result = sim_template(seed, n, n_reps, n_cores, 5)

 
    return result

if __name__ == "__main__":
    print("Functions loaded. Call sim_template from the shell.")
