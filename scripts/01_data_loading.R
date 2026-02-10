# scripts/01_data_loading.R
# Purpose: Load and preprocess the OWID COVID-19 dataset for BRICS countries

library(tidyverse)
library(lubridate)
library(here)
library(writexl)
library(tidyr)

# Function to load the raw data and filter for BRICS countries
load_owid_data <- function(path = here("data", "owid-covid-data.csv")) {
  message("Loading OWID COVID-19 data...")
  raw_data <- read_csv(path, show_col_types = FALSE)
  
  # Define BRICS country codes
  brics_codes <- c("BRA", "RUS", "IND", "CHN", "ZAF")
  
  # Filter data for BRICS countries only
  brics_data <- raw_data %>%
    filter(iso_code %in% brics_codes)
  
  # Select specific variables of interest
  selected_vars <- c("iso_code", "location", "date",
                     "total_cases", "new_cases", "total_deaths", "new_deaths",
                     "total_cases_per_million", "new_cases_per_million",
                     "total_deaths_per_million", "new_deaths_per_million")
  brics_data_subset <- brics_data %>%
    select(all_of(selected_vars))
  
  message("Data loaded and filtered for BRICS countries.")
  return(brics_data_subset)
}

# Function to preprocess the data
preprocess_data <- function(data) {
  message("Preprocessing data...")
  
  processed_data <- data %>%
    mutate(
      # Create epidemiological week variable
      epiWeek = isoweek(date),
      # Handle missing values for new cases/deaths by setting them to 0
      new_cases = ifelse(is.na(new_cases), 0, new_cases),
      new_deaths = ifelse(is.na(new_deaths), 0, new_deaths),
      # Ensure date is in Date format
      date = as.Date(date)
    ) %>%
    arrange(location, date) # Sort by location and date for clarity
  
  message("Data preprocessing completed.")
  return(processed_data)
}

# --- Main execution ---
if (!exists("processed_brics_data")) { # Only run if not already loaded
  raw_brics_data <- load_owid_data()
  processed_brics_data <- preprocess_data(raw_brics_data)
  
  # Save the processed data
  write_csv(processed_brics_data, here("data", "brics_covid_processed.csv"))
  # Also save as xlsx if needed
  write_xlsx(processed_brics_data, here("data", "brics_covid_processed.xlsx"))
  
  message("Processed data saved to data/ directory.")
}

# Optionally, make the final dataset available globally if running interactively
# assign("brics_covid_final", processed_brics_data, envir = globalenv())
