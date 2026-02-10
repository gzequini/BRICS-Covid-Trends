# scripts/03_modeling_segmented.R
# Purpose: Apply segmented regression models (Joinpoint analysis) to BRICS COVID-19 trends
# Calculates Average Annual Percent Change (AAPC)

library(tidyverse)
library(lubridate)
library(here)
library(segmented) # For segmented regression

# Load the processed data
load_data <- function() {
  path <- here("data", "brics_covid_processed.csv")
  if (file.exists(path)) {
    message("Loading processed data for modeling...")
    return(read_csv(path, show_col_types = FALSE))
  } else {
    stop("Processed data file not found. Run 01_data_loading.R first.")
  }
}

# Function to perform segmented regression on a single time series (country & variable)
perform_segmented_regression <- function(country_data, outcome_var, max_breakpoints = 5) {
  # Prepare data for modeling (ensure numeric date and outcome)
  model_data <- country_data %>%
    mutate(
      numeric_date = as.numeric(date), # Convert date to numeric for regression
      outcome = !!sym(outcome_var)
    ) %>%
    filter(!is.na(outcome), !is.infinite(outcome)) # Remove NAs and Inf values
  
  if (nrow(model_data) < 10) { # Check if enough data points exist after filtering
    warning(paste("Insufficient data points for", unique(country_data$location), "and", outcome_var))
    return(NULL)
  }
  
  # Fit initial linear model
  initial_lm <- lm(outcome ~ numeric_date, data = model_data)
  
  # Attempt segmented regression with automatic breakpoint estimation up to max_breakpoints
  # Using a grid search approach within the control parameters might be better,
  # but for simplicity, we'll try a fixed number initially or use psi if needed.
  # Here, we'll use a simpler approach with npsi if the algorithm struggles with psi estimation.
  segmented_model <- tryCatch({
    segmented(initial_lm, seg.Z = ~ numeric_date, npsi = max_breakpoints, control = seg.control(display = FALSE))
  }, error = function(e) {
    # If npsi fails, try with fewer breakpoints or default psi estimation
    warning("Initial segmented fit failed for ", unique(country_data$location), " - ", outcome_var, ". Trying with 1 breakpoint.")
    tryCatch({
      segmented(initial_lm, seg.Z = ~ numeric_date, npsi = 1, control = seg.control(display = FALSE))
    }, error = function(e2) {
      warning("Segmented fit failed completely for ", unique(country_data$location), " - ", outcome_var, ". Returning NULL.")
      return(NULL)
    })
  })
  
  return(segmented_model)
}

# Function to calculate AAPC from a fitted segmented model
calculate_aapc <- function(segmented_fit_obj) {
  if (is.null(segmented_fit_obj) || !inherits(segmented_fit_obj, "segmented")) {
    # Se o objeto não for um modelo segmentado válido, não tenta calcular AAPC
    message("Model object is not a valid segmented model for AAPC calculation.")
    return(list(AAPC = NA_real_, CI_lower = NA_real_, CI_upper = NA_real_))
  }
  
  # Calcular AAPC somente se o modelo for válido
  aapc_results <- tryCatch({
    # Verifica se o modelo tem breakpoints suficientes para calcular AAPC de forma significativa
    # Se não houver breakpoints (ou seja, é apenas uma regressão linear), o AAPC é simplesmente a inclinação do modelo original
    if (length(segmented_fit_obj$psi) == 0) {
      # Sem breakpoints, AAPC não se aplica no sentido segmentado, retorna NA ou a inclinação linear
      message("Model has no breakpoints; AAPC not applicable in segmented sense.")
      return(list(AAPC = NA_real_, CI_lower = NA_real_, CI_upper = NA_real_))
    }
    
    # Se houver breakpoints, tenta calcular o AAPC
    aapc_res <- aapc(segmented_fit_obj, exp.it = FALSE, conf.level = 0.95)
    # Verifica o tipo de objeto retornado por aapc()
    if (is.list(aapc_res) && all(c("aapc", "conf.int") %in% names(aapc_res))) {
      # Formato esperado: lista com 'aapc' e 'conf.int'
      list(
        AAPC = aapc_res$aapc,
        CI_lower = aapc_res$conf.int[1],
        CI_upper = aapc_res$conf.int[2]
      )
    } else if (is.numeric(aapc_res) && length(aapc_res) >= 3) {
      # Formato alternativo: vetor numérico (provavelmente AAPC, IC_inf, IC_sup)
      # Assumindo ordem: AAPC, Lower CI, Upper CI
      message("aapc() returned a numeric vector, attempting to parse.")
      list(
        AAPC = aapc_res[1],
        CI_lower = aapc_res[2],
        CI_upper = aapc_res[3]
      )
    } else {
      # Qualquer outro formato é considerado inesperado
      warning("aapc() returned unexpected format: ", class(aapc_res), " with length ", length(aapc_res))
      list(AAPC = NA_real_, CI_lower = NA_real_, CI_upper = NA_real_)
    }
  }, error = function(e) {
    # Captura erros específicos da função aapc()
    warning("AAPC calculation failed: ", e$message)
    list(AAPC = NA_real_, CI_lower = NA_real_, CI_upper = NA_real_)
  })
  
  return(aapc_results)
}

# --- Main execution ---
if (!exists("brics_covid_final")) {
  brics_covid_final <- load_data()
}

# Define countries and outcomes to model
countries <- unique(brics_covid_final$location)
outcomes <- c("new_cases", "new_deaths")

results_list <- list()

for (country in countries) {
  cat("\nProcessing country:", country, "\n")
  country_data <- brics_covid_final %>% filter(location == country)
  
  for (outcome in outcomes) {
    cat("  Processing outcome:", outcome, "\n")
    segmented_fit <- perform_segmented_regression(country_data, outcome_var = outcome, max_breakpoints = 3) # Reduced for stability
    aapc_vals <- calculate_aapc(segmented_fit)
    
    # Store results
    results_list[[paste0(country, "_", outcome)]] <- list(
      Country = country,
      Outcome = outcome,
      Segmented_Model_Fitted = !is.null(segmented_fit) && inherits(segmented_fit, "segmented"),
      AAPC = aapc_vals$AAPC,
      AAPC_CI_Lower = aapc_vals$CI_lower,
      AAPC_CI_Upper = aapc_vals$CI_upper,
      Model_Object = segmented_fit # Store for potential further diagnostics later
    )
  }
}

# Combine results into a single dataframe
modeling_results <- map_dfr(results_list, function(x) {
  tibble(
    Country = x$Country,
    Outcome = x$Outcome,
    Segmented_Model_Fitted = x$Segmented_Model_Fitted,
    AAPC = x$AAPC,
    AAPC_CI_Lower = x$AAPC_CI_Lower,
    AAPC_CI_Upper = x$AAPC_CI_Upper
  )
})

# Print results
print(modeling_results)

# Export results table
write_csv(modeling_results, here("outputs", "modeling_results_aapc.csv"))
message("Modeling results (AAPC) exported to outputs/ directory.")

# Optional: Basic validation - check R-squared for the fitted models where possible
validate_models <- function(results_df) {
  r_squared_values <- map_dbl(seq_len(nrow(results_df)), function(i) {
    row <- results_df[i, ]
    if(row$Segmented_Model_Fitted) {
      # Retrieve the stored model object from the full list
      model_obj <- results_list[[paste0(row$Country, "_", row$Outcome)]]$Model_Object
      if (!is.null(model_obj) && inherits(model_obj, "segmented")) {
        return(summary(model_obj)$adj.r.squared) # Use adjusted R-squared
      }
    }
    return(NA_real_)
  })
  results_df$Adj_R_Squared <- r_squared_values
  return(results_df)
}

# Apply validation
modeling_results_validated <- validate_models(modeling_results)
write_csv(modeling_results_validated, here("outputs", "modeling_results_aapc_validated.csv"))
message("Validated modeling results exported to outputs/ directory.")

message("Modeling completed.")

