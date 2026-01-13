# 1. Install the database (Run this once)
install.packages("zipcodeR")

library(tidyverse)
library(zipcodeR)

# 2. Load Data
df <- read_csv("property_locations_final.csv")

# 3. MATCH ZIP TO COUNTY (The Fast Way)
df_counties <- df %>%
  # EXTRACT ZIP: We use trimws() to clean spaces and regex to grab the LAST 5 digits
  # This prevents "12913 Westpark Pl" from being read as Zip 12913 (New York)
  mutate(Zip = str_extract(trimws(Address), "\\d{5}$")) %>%
  
  # JOIN with the built-in US Zip Code Database
  left_join(zip_code_db, by = c("Zip" = "zipcode")) %>%
  
  # GROUP & RANK
  group_by(`City/Market`, county) %>%
  summarise(
    Property_Count = n(),
    Avg_Rent = mean(`Rent Income`, na.rm = TRUE),
    .groups = "drop" # Ungroup after summarizing
  ) %>%
  arrange(`City/Market`, desc(Property_Count)) %>%
  
  # TOP 3 PER MARKET
  group_by(`City/Market`) %>%
  slice_head(n = 3)

# 4. VIEW RESULTS
print(df_counties)

# 5. SAVE
write_csv(df_counties, "top_counties_by_market.csv")