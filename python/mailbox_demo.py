from multiprocessing import Manager
from multiprocessing.pool import Pool
import time

def worker(worker_id, mailboxes, barrier):

    if worker_id == 0:
        mailboxes[1][:] = [2, 3, 7]
        
    # wait until all worker reach this point
    # barrier.wait()
   
    if worker_id == 1:
        mailboxes[2][:] = mailboxes[1][:]
    
    if worker_id == 2:
        mailboxes[0].append(200)

    return

def mailbox_demo():

    # create a manager to to tend to shared memory objects
    with Manager() as manager:

        # shared dictionary with one mailbox per worker
        mailboxes = manager.dict({
            0: manager.list(),
            1: manager.list(),
            2: manager.list()
        })

        # shared barrier
        barrier = manager.Barrier(3)

        # information to be sent to each process 
        set_up = [
            [0, mailboxes, barrier],
            [1, mailboxes, barrier],
            [2, mailboxes, barrier]
        ]

        # create the pool and send information to the workers
        with Pool(processes=3) as pool:
            pool.starmap(worker, set_up)

        final_mailboxes = {k: list(v) for k, v in mailboxes.items()}

    return final_mailboxes

# Protect against multiple pool creations
if __name__ == "__main__":
    print(mailbox_demo())
