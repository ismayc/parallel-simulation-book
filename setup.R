# Setup script for "Parallel Simulation Experiments on a Personal Computer"
# Installs the R packages used by the examples in this repository.
# Run once from the repository root:
#   Rscript setup.R

needed <- c(
  "dqrng",        # PCG64 generator with multiple independent streams
  "matrixStats",  # fast column-wise quantiles (colQuantiles)
  "bench"         # timing experiments
)
# The 'parallel' package ships with R itself, so it is not installed here.

missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]

if (length(missing) == 0) {
  message("All required R packages are already installed.")
} else {
  message("Installing: ", paste(missing, collapse = ", "))
  install.packages(missing, repos = "https://cloud.r-project.org")
}
