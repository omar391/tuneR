# tuneR Benchmark Report

## Objective

Measure the current runtime trade-off between exhaustive `grid` search and `random` search for block-sPLSDA tuning in the `tuneR` working tree.

## Environment

- Package under test: local `tuneR` working tree loaded with `pkgload::load_all()`
- Runtime: R 4.5.3
- Benchmark script: `benchmark/run_search_benchmark.R`
- Results: `benchmark/results/`

## Benchmark Design

- Dataset: controlled synthetic block-sPLSDA fixture with 90 samples, 180 genes, 60 miRNAs, and 3 balanced classes
- Search space: `ncomp = 1:5`, `genes keepX = 10/20/40/60/80`, `mirnas keepX = 5/10/15/20/25`
- Exhaustive space size: 125 combinations
- Random-search sample size: 50 combinations
- Cross-validation: 3 folds
- Repetitions: seeds `101`, `202`, and `303`
- Primary quality metric: best observed classification accuracy
- Primary runtime metric: elapsed wall-clock seconds

## Results

- `grid` median elapsed time: `51.222s`
- `random` median elapsed time: `20.249s`
- Median wall-time reduction: `60.5%`
- `grid` median best accuracy: `1.000`
- `random` median best accuracy: `1.000`
- `grid` coverage: `125/125` combinations
- `random` coverage: `50/125` combinations

## Interpretation

On this controlled fixture, `random` search kept the best observed accuracy while testing only 40% of the search space and reducing median wall time by 60.5%. That makes the speed claim supportable for this benchmarked workload, but not as a blanket claim for every mixOmics dataset.

## Threats To Validity

- The workload is synthetic, not a published biological benchmark.
- The benchmark compares `tuneR` search strategies against each other, not yet against the native `mixOmics` tuning path.
- Both strategies emitted `The SGCCA algorithm did not converge` warnings on some runs, so warning counts should be tracked alongside elapsed time.
- The current classification `q2_score` output is not used for the headline claim; the benchmark relies on accuracy and error rate instead.

## Backlog

See `benchmark/tasks.md`.
