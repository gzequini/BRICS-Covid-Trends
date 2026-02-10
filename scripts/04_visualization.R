# scripts/04_visualization.R
# Purpose: Contain reusable functions for plotting

library(ggplot2)
library(viridis)
library(rlang) # Adicionado para sym() e !! (bang-bang)

# Function to create a standardized time series plot for a single country and variable
plot_single_country_series <- function(data, country_name, var, title_suffix = "") {
  # Converter o nome da variável (string) para um símbolo
  var_sym <- sym(var)
  
  filtered_data <- data %>% filter(location == country_name)
  
  p <- filtered_data %>%
    # Usar !!var_sym dentro de aes() para injetar o símbolo
    ggplot(aes(x = date, y = !!var_sym)) +
    geom_line(color = "steelblue", alpha = 0.8) +
    labs(
      title = paste("COVID-19", title_suffix, "-", country_name),
      x = "Date",
      y = title_suffix,
      caption = "Source: Our World in Data (OWID)"
    ) +
    theme_minimal() +
    theme(plot.title = element_text(hjust = 0.5))
  
  return(p)
}

# Function to plot segmented regression results (mantida como está, pois não usa aes_string)
plot_segmented_trend <- function(data, segmented_model, country_name, outcome_var) {
  if (is.null(segmented_model) || !inherits(segmented_model, "segmented")) {
    warning("Invalid model object provided for plotting.")
    return(NULL)
  }
  
  # Prepare data for plotting
  plot_data <- data %>%
    mutate(numeric_date = as.numeric(date))
  
  # Create the base plot
  outcome_sym <- sym(outcome_var) # Converter outcome_var para símbolo também
  
  p <- plot_data %>%
    ggplot(aes(x = date, y = !!outcome_sym)) + # Usar !! aqui também
    geom_point(alpha = 0.3) + # Plot raw data points
    geom_line(aes(y = fitted(segmented_model)), color = "red", linewidth = 1) + # Plot fitted segmented line
    labs(
      title = paste("Segmented Trend for", outcome_var, "in", country_name),
      subtitle = paste("AAPC:", round(aapc(segmented_model, exp.it = FALSE, conf.level = 0.95)$aapc, 2)),
      x = "Date",
      y = outcome_var,
      caption = "Red line shows segmented regression fit"
    ) +
    theme_minimal()
  
  return(p)
}

