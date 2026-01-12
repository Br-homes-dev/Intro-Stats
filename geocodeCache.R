library(tidyverse)
library(readxl)
library(tidygeocoder)

# 1. LOAD (Use skip = 1 to get the headers on Row 2)
df_raw <- read_excel("Loan Tape.xlsx", skip = 1)

# 2. CLEAN ADDRESSES
# We will fix "OKC" and "MWC" directly in the address, and NOT append an extra city at the end.
df_clean <- df_raw %>%
  filter(Status %in% c("in Program", "In Program", "Rented")) %>%
  select(Address, `City/Market`, Status, `Rent Income`, `Square Footage`, `Year Built`) %>%
  mutate(
    # Fix common abbreviations that confuse geocoders
    Clean_Address = Address %>%
      str_replace_all("OKC,", "Oklahoma City,") %>%
      str_replace_all("MWC,", "Midwest City,") %>%
      str_replace_all("Ok7", "OK 7") # Fixes typo like "Ok73119"
  )

# 3. GEOCODE (Using US Census)
# This uses the cleaned address column directly
cat("Starting geocode on", nrow(df_clean), "properties...\n")

df_geocoded <- df_clean %>%
  geocode(
    address = Clean_Address, 
    method = 'census', 
    mode = 'single',    # 'single' is more reliable than 'batch' for mixed data
    lat = latitude, 
    long = longitude
  )

# 4. CHECK RESULTS
# Count how many failed (NA)
failures <- sum(is.na(df_geocoded$latitude))
cat("Finished. Number of failures:", failures, "\n")

# 1. Filter out the failures
df_failed <- df_geocoded %>% filter(is.na(latitude))
df_success <- df_geocoded %>% filter(!is.na(latitude))

cat("Attempting to fix", nrow(df_failed), "failures with OSM...\n")

# 2. Try OSM for the failures (it's better for new/rural streets)
df_fixed <- df_failed %>%
  select(-latitude, -longitude) %>% # Remove the empty NA columns
  geocode(address = Clean_Address, method = 'osm', lat = latitude, long = longitude)

# 3. Combine them back together
df_final <- bind_rows(df_success, df_fixed)

# 4. Save the final "Golden" dataset
write_csv(df_final, "property_locations_final.csv")
cat("Final count of valid locations:", sum(!is.na(df_final$latitude)))

# 5. SAVE
write_csv(df_geocoded, "property_locations_v2.csv")