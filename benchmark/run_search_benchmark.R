suppressPackageStartupMessages({
  library(jsonlite)
  library(pkgload)
})

get_script_path <- function() {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg) == 0) {
    stop("This script must be run with Rscript.")
  }
  sub("^--file=", "", file_arg[[1]])
}

project_root <- normalizePath(file.path(dirname(get_script_path()), ".."))
results_dir <- file.path(project_root, "benchmark", "results")
dir.create(results_dir, recursive = TRUE, showWarnings = FALSE)

pkgload::load_all(project_root, quiet = TRUE)

create_dataset <- function(seed = 20260313) {
  set.seed(seed)

  n_samples <- 90
  n_genes <- 180
  n_mirnas <- 60
  classes <- factor(rep(c("A", "B", "C"), each = n_samples / 3))

  X1 <- matrix(rnorm(n_samples * n_genes), nrow = n_samples, ncol = n_genes)
  X2 <- matrix(rnorm(n_samples * n_mirnas), nrow = n_samples, ncol = n_mirnas)

  class_effects <- model.matrix(~ classes - 1)
  gene_signal <- matrix(rnorm(3 * 18, sd = 1.1), nrow = 3)
  mirna_signal <- matrix(rnorm(3 * 8, sd = 0.9), nrow = 3)

  X1[, 1:18] <- X1[, 1:18] + class_effects %*% gene_signal * 2.2
  X2[, 1:8] <- X2[, 1:8] + class_effects %*% mirna_signal * 1.9

  colnames(X1) <- paste0("Gene_", seq_len(n_genes))
  colnames(X2) <- paste0("miRNA_", seq_len(n_mirnas))

  list(
    X = list(genes = X1, mirnas = X2),
    Y = classes
  )
}

run_search <- function(search_type, seed, data, ncomp_values, test_keepX, n_random = 50) {
  warning_messages <- character()

  set.seed(seed)
  elapsed_seconds <- system.time({
    result <- withCallingHandlers(
      tune(
        method = "block.splsda",
        data = data,
        ncomp = ncomp_values,
        test.keepX = test_keepX,
        search_type = search_type,
        n_random = n_random,
        nfolds = 3,
        stratified = TRUE
      ),
      warning = function(warning_condition) {
        warning_messages <<- c(warning_messages, conditionMessage(warning_condition))
        invokeRestart("muffleWarning")
      }
    )
  })[["elapsed"]]

  total_space <- length(ncomp_values) * prod(vapply(test_keepX, length, integer(1)))

  data.frame(
    strategy = search_type,
    seed = seed,
    elapsed_seconds = elapsed_seconds,
    combinations_tested = nrow(result$results_matrix),
    total_space = total_space,
    coverage_ratio = nrow(result$results_matrix) / total_space,
    best_accuracy = max(result$results_matrix$accuracy_mean, na.rm = TRUE),
    best_error_rate = min(result$results_matrix$error_rate_mean, na.rm = TRUE),
    warning_count = length(warning_messages),
    warning_sample = paste(unique(head(warning_messages, 3)), collapse = " | "),
    stringsAsFactors = FALSE
  )
}

summarize_strategy <- function(strategy_name, raw_runs) {
  strategy_runs <- raw_runs[raw_runs$strategy == strategy_name, , drop = FALSE]

  data.frame(
    strategy = strategy_name,
    runs = nrow(strategy_runs),
    median_elapsed_seconds = median(strategy_runs$elapsed_seconds),
    mean_elapsed_seconds = mean(strategy_runs$elapsed_seconds),
    median_best_accuracy = median(strategy_runs$best_accuracy),
    median_best_error_rate = median(strategy_runs$best_error_rate),
    median_combinations_tested = median(strategy_runs$combinations_tested),
    median_coverage_ratio = median(strategy_runs$coverage_ratio),
    median_warning_count = median(strategy_runs$warning_count),
    stringsAsFactors = FALSE
  )
}

benchmark_data <- create_dataset()
ncomp_values <- 1:5
test_keepX <- list(
  genes = c(10, 20, 40, 60, 80),
  mirnas = c(5, 10, 15, 20, 25)
)
benchmark_seeds <- c(101, 202, 303)

raw_runs <- do.call(
  rbind,
  lapply(benchmark_seeds, function(seed) {
    rbind(
      run_search("grid", seed, benchmark_data, ncomp_values, test_keepX),
      run_search("random", seed, benchmark_data, ncomp_values, test_keepX)
    )
  })
)

summary_df <- do.call(
  rbind,
  lapply(c("grid", "random"), summarize_strategy, raw_runs = raw_runs)
)

grid_summary <- summary_df[summary_df$strategy == "grid", , drop = FALSE]
random_summary <- summary_df[summary_df$strategy == "random", , drop = FALSE]

comparison <- data.frame(
  metric = c(
    "median_time_reduction_pct",
    "median_accuracy_delta_pct_points",
    "coverage_delta_pct_points"
  ),
  value = c(
    (1 - (random_summary$median_elapsed_seconds / grid_summary$median_elapsed_seconds)) * 100,
    (random_summary$median_best_accuracy - grid_summary$median_best_accuracy) * 100,
    (random_summary$median_coverage_ratio - grid_summary$median_coverage_ratio) * 100
  ),
  stringsAsFactors = FALSE
)

write.csv(raw_runs, file.path(results_dir, "raw_runs.csv"), row.names = FALSE)
write.csv(summary_df, file.path(results_dir, "summary.csv"), row.names = FALSE)
write.csv(comparison, file.path(results_dir, "comparison.csv"), row.names = FALSE)

jsonlite::write_json(
  list(
    config = list(
      benchmark_seeds = benchmark_seeds,
      ncomp_values = ncomp_values,
      test_keepX = test_keepX,
      n_random = 50,
      nfolds = 3
    ),
    raw_runs = raw_runs,
    summary = summary_df,
    comparison = comparison
  ),
  file.path(results_dir, "summary.json"),
  auto_unbox = TRUE,
  pretty = TRUE
)

jsonlite::write_json(
  raw_runs,
  file.path(results_dir, "raw_runs.json"),
  auto_unbox = TRUE,
  pretty = TRUE
)

writeLines(capture.output(sessionInfo()), file.path(results_dir, "environment.txt"))

cat("Benchmark complete.\n")
print(summary_df)
print(comparison)
