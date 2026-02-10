# scripts/02_eda.R
# Purpose: Perform Exploratory Data Analysis on the BRICS COVID-19 dataset

library(tidyverse)
library(lubridate)
library(here)
source(here("scripts", "04_visualization.R")) # Source visualization helpers

# Load the processed data
load_data <- function() {
  path <- here("data", "brics_covid_processed.csv")
  if (file.exists(path)) {
    message("Loading processed data from ", path)
    return(read_csv(path, show_col_types = FALSE))
  } else {
    stop("Processed data file not found. Run 01_data_loading.R first.")
  }
}

# Generate summary statistics by country
generate_summary_stats <- function(data) {
  message("Generating summary statistics...")
  summary_stats <- data %>%
    group_by(location) %>%
    summarise(
      Mean_New_Cases = mean(new_cases, na.rm = TRUE),
      Median_New_Cases = median(new_cases, na.rm = TRUE),
      SD_New_Cases = sd(new_cases, na.rm = TRUE),
      Min_Date = min(date, na.rm = TRUE),
      Max_Date = max(date, na.rm = TRUE),
      Total_Observations = n(),
      Missing_New_Cases = sum(is.na(new_cases)),
      Missing_New_Deaths = sum(is.na(new_deaths)),
      .groups = 'drop'
    )
  print(summary_stats)
  # Export summary stats
  write_csv(summary_stats, here("outputs", "summary_statistics.csv"))
  message("Summary statistics exported to outputs/ directory.")
}

# Plot time series for new cases and deaths
plot_time_series <- function(data) {
  message("Creating time series plots...")
  
  # Overall plot for all BRICS countries
  p_all_cases <- data %>%
    ggplot(aes(x = date, y = new_cases, color = location)) +
    geom_line(alpha = 0.7) +
    scale_color_viridis_d(name = "Country") +
    labs(
      title = "Daily New COVID-19 Cases - BRICS Countries",
      subtitle = "Time Series Overview (2020-2022)",
      x = "Date",
      y = "New Cases",
      caption = "Source: Our World in Data (OWID)"
    ) +
    theme_minimal()
  
  p_all_deaths <- data %>%
    ggplot(aes(x = date, y = new_deaths, color = location)) +
    geom_line(alpha = 0.7) +
    scale_color_viridis_d(name = "Country") +
    labs(
      title = "Daily New COVID-19 Deaths - BRICS Countries",
      subtitle = "Time Series Overview (2020-2022)",
      x = "Date",
      y = "New Deaths",
      caption = "Source: Our World in Data (OWID)"
    ) +
    theme_minimal()
  
  # Per country plots
  p_country_cases_list <- data %>%
    split(.$location) %>%
    map(~{
      .x %>%
        ggplot(aes(x = date, y = new_cases)) +
        geom_line(color = "steelblue", alpha = 0.7) +
        facet_wrap(~ location, scales = "free_y") +
        labs(
          title = "Daily New COVID-19 Cases by Country",
          x = "Date",
          y = "New Cases",
          caption = "Source: Our World in Data (OWID)"
        ) +
        theme_minimal()
    })
  
  # Example: Plot for one specific country (Brazil)
  p_brazil_cases <- plot_single_country_series(
    data = data,
    country_name = "Brazil",
    var = "new_cases",
    title_suffix = "New Cases"
  )
  
  # Save plots
  ggsave(here("figures", "ts_all_new_cases.png"), p_all_cases, width = 12, height = 6, dpi = 300)
  ggsave(here("figures", "ts_all_new_deaths.png"), p_all_deaths, width = 12, height = 6, dpi = 300)
  # ggsave(here("figures", "ts_per_country_new_cases.png"), p_country_cases_list[[1]], width = 12, height = 8, dpi = 300) # This needs more logic for multiple facets
  ggsave(here("figures", "ts_brazil_new_cases.png"), p_brazil_cases, width = 10, height = 6, dpi = 300)
  message("Time series plots saved to figures/ directory.")
}


# --- Main execution ---
if (!exists("brics_covid_final")) { # Attempt to load if not in environment
  brics_covid_final <- load_data()
}

generate_summary_stats(brics_covid_final)
plot_time_series(brics_covid_final)

message("EDA completed.")
