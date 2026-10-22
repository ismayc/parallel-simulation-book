# Parallel Simulation Experiments on a Personal Computer

Code accompanying the book *Parallel Simulation Experiments on a Personal
Computer* by R. L. Eubank and Chester Ismay (CRC Press).

This repository contains the two parallel simulation templates developed in
the book — `sim_template.R` (Chapter 3) and `sim_template.py` (Chapter 4) —
together with the worker scripts for every example, the epidemic case study,
the timing/benchmark drivers behind the book's tables, and the appendix code.

## Packages

The templates and workers are also available as installable packages, one
per language. Each generalizes the book's template by taking the worker as an
argument instead of reading it from a fixed file name, and each ships the
book's example workers, the timing helper, and a test suite pinned to the
numbers printed in the book.

- R: [simstreams](https://github.com/ismayc/simstreams), documented at
  <https://ismayc.github.io/simstreams/>

  ```r
  # install.packages("remotes")
  remotes::install_github("ismayc/simstreams")

  library(simstreams)
  out <- sim_template(pi_worker, 1234, 100, 1000000, 4)
  mean(bind_results(out))
  ```

- Python: [simstreams-python](https://github.com/ismayc/simstreams-python),
  documented at <https://ismayc.github.io/simstreams-python/>

  ```
  python3 -m pip install git+https://github.com/ismayc/simstreams-python
  ```

  ```python
  import numpy as np
  from simstreams import sim_template, pi_worker

  if __name__ == "__main__":
      out = sim_template(pi_worker, 1234, 100, 1000000, 4)
      print(np.concatenate(out).mean())
  ```

The scripts in this repository stay as printed in the book; the packages are
for readers who want to run their own simulations without copying files.

## Setup

Clone the repository, then install the packages the examples depend on
(once, before you start):

```
# R packages: dqrng, matrixStats, bench
Rscript setup.R

# Python packages: numpy, matplotlib
python3 -m pip install -r requirements.txt
```

Any reasonably modern multicore laptop or desktop is enough; macOS, Linux,
and Windows all work. Only the optional GPU example in Chapter 8 needs
specialized hardware.

## How the templates find your worker

Both templates load an estimation "worker" from a fixed filename in the same
directory:

- `sim_template.R` runs `source("sim_worker.R")`
- `sim_template.py` runs `from sim_worker import worker`

You supply the worker: write your data-generation and estimation code in
`sim_worker.R` / `sim_worker.py`, following the sketch in Chapters 3 and 4.
To run a book example, copy that example's worker over the default:

```
# e.g. the Cauchy interquartile-range example
cp R/IQR_worker.R    R/sim_worker.R
cp python/cauchy_worker.py python/sim_worker.py
```

As shipped, `sim_worker.R` and `sim_worker.py` are copies of the π-estimation
workers (`pi_worker.R` / `pi_worker.py`), so the templates run the Chapter 3/4
π example out of the box:

```r
# R (from the R/ directory)
source("sim_template.R")
mean(unlist(sim_template(1234, 100, 1000000, 4)))
```

```python
# Python (from the python/ directory; the __main__ guard matters on
# macOS and Windows — see Chapter 4)
from sim_template import sim_template
import numpy as np

if __name__ == "__main__":
    out = sim_template(1234, 100, 1000000, 4)
    print(np.concatenate(out).mean())
```

## Repository layout

```
R/
  sim_template.R          parallel simulation template (Chapter 3)
  sim_template_serial.R   serial version, for comparison
  sim_worker.R            default worker (copy of pi_worker.R)
  pi_worker.R             estimating pi by dart throwing
  IQR_worker.R            Cauchy scale via interquartile range
  regression_worker.R     segmented-regression bootstrap (Chapter 5)
  timing/                 benchmark drivers + results behind the book's tables
python/
  sim_template.py         parallel simulation template (Chapter 4)
  sim_worker.py           default worker (copy of pi_worker.py)
  pi_worker.py            estimating pi by dart throwing
  cauchy_worker.py        Cauchy scale via interquartile range
  sim_template_epidemic.py  epidemic-adapted template with migration (Chapter 6)
  epidemic_driver.py      SIRD epidemic case study driver
  epidemic_functions.py   epidemic model functions
  epidemic_worker.py      per-town epidemic worker
  plot_epidemic.py        plot epidemic trajectories (Appendix A)
  mailbox_demo.py         inter-process communication demo (Chapter 6)
  pcg8.py                 toy 8-bit PCG generator (Appendix C)
  PCG8_output.csv         full 256-state output of the toy generator
  timing/                 benchmark drivers + results behind the book's tables
setup.R                   installs the required R packages
requirements.txt          installs the required Python packages
```

The GPU example from Chapter 8 lives in `python/cauchy_gpu_worker.py` and
`python/timed_cauchy_driver.py`; it requires an NVIDIA GPU with CUDA 13 and
the CuPy package (see the chapter for setup).

The `book/` directory holds the bookdown source for the web version of the
book; pushes touching it trigger the GitHub Actions workflow in
`.github/workflows/build-book.yml`, which renders the HTML and pushes it to
the `site` branch. The Netlify site (parallel-simulation-book.netlify.app) is
linked to this repository with its production branch set to `site` and no
build command, so it publishes that branch as-is.

## Reproducibility notes

- Every example seeds its generators explicitly, so results are reproducible
  for a fixed seed **and** a fixed number of cores (`n_cores`); changing the
  worker count changes the stream layout. See Chapter 7.
- The `timing/` directories include the machines' recorded results
  (`summary.csv`, `raw_timings.csv`, `environment.txt`) used for the tables
  in Chapters 3-5. Your absolute times will differ; the speed-up patterns
  are the point.

## License

MIT — see [LICENSE](LICENSE).
