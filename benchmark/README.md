# tuneR Search Benchmark

This folder contains a reproducible benchmark for the current `tuneR` working tree.

## Objective

Measure the wall-clock trade-off between:

- exhaustive `grid` search across a fixed parameter space
- `random` search over the same space with `n_random = 50`

The benchmark uses a controlled synthetic block-sPLSDA dataset with injected class signal so the runtime comparison is stable and the best observed classification accuracy remains meaningful.

## What It Produces

Running the benchmark writes machine-readable artifacts to `benchmark/results/`:

- `raw_runs.csv`
- `raw_runs.json`
- `summary.csv`
- `summary.json`
- `environment.txt`

## How To Run

From the repository root:

```bash
Rscript benchmark/run_search_benchmark.R
```

The script loads the local working tree with `pkgload::load_all()`, so the results reflect the code currently in the repo rather than an older installed package.
