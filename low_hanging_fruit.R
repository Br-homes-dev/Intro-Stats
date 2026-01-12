library(tidyverse)
library(scales) # For nice formatting of $ and %

# 1. Load your final clean data
df <- read_csv("property_locations_final.csv")

# --- ANALYSIS 1: THE "GOLDEN METRIC" (Rent per Sq Ft) ---
df <- df %>%
  mutate(
    Rent_Per_SqFt = `Rent Income` / `Square Footage`
  )

# View the distribution
summary(df$Rent_Per_SqFt)

# Visualization: Histogram of Rent Efficiency
ggplot(df, aes(x = Rent_Per_SqFt)) +
  geom_histogram(binwidth = 0.1, fill = "steelblue", color = "white") +
  theme_minimal() +
  labs(
    title = "Portfolio Efficiency: Rent per Square Foot",
    subtitle = "Most properties should cluster around the mean. Left-side tails are opportunities.",
    x = "Rent per Sq Ft ($)",
    y = "Count of Properties"
  )

# --- ANALYSIS 2: MARKET COMPARISON ---
market_stats <- df %>%
  group_by(`City/Market`) %>%
  summarise(
    Count = n(),
    Avg_Rent = mean(`Rent Income`, na.rm = TRUE),
    Avg_SqFt = mean(`Square Footage`, na.rm = TRUE),
    Avg_Rent_Per_SqFt = mean(Rent_Per_SqFt, na.rm = TRUE)
  ) %>%
  arrange(desc(Avg_Rent_Per_SqFt))

print(market_stats)

# --- ANALYSIS 3: VINTAGE CURVE (Age vs. Rent) ---
# Group by Decade to see if newer homes actually rent for more
df_vintage <- df %>%
  mutate(Decade_Built = floor(`Year Built` / 10) * 10) %>%
  group_by(Decade_Built) %>%
  summarise(
    Avg_Rent = mean(`Rent Income`, na.rm = TRUE),
    Avg_Rent_Per_SqFt = mean(Rent_Per_SqFt, na.rm = TRUE),
    Count = n()
  )

# Plot: Do newer homes command higher rent/sqft?
ggplot(df_vintage, aes(x = Decade_Built, y = Avg_Rent_Per_SqFt)) +
  geom_line(color = "darkgreen", size = 1) +
  geom_point(size = 3) +
  theme_minimal() +
  labs(
    title = "Vintage Curve: Does Age Matter?",
    x = "Decade Built",
    y = "Average Rent per Sq Ft ($)"
  )

# --- ANALYSIS 4: OUTLIER DETECTION ("Fat Finger" Check) ---
# 1. Undervalued: Rent < $600
cheap_rentals <- df %>%
  filter(`Rent Income` < 600) %>%
  select(Address, `City/Market`, `Rent Income`, `Square Footage`)

# 2. Data Errors: Huge or Tiny Houses
weird_sizes <- df %>%
  filter(`Square Footage` < 500 | `Square Footage` > 4000) %>%
  select(Address, `City/Market`, `Rent Income`, `Square Footage`)

print("Potential Low Rent Outliers:")
print(cheap_rentals)

print("Potential Size Data Errors:")
print(weird_sizes)