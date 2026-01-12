library(leaflet)
library(dplyr)

# 1. Prepare Data (Filter for valid lat/long)
map_data <- df_final %>%
  filter(!is.na(latitude) & !is.na(longitude)) %>%
  mutate(
    Rent_Per_SqFt = `Rent Income` / `Square Footage`,
    Popup_Text = paste0(
      "<b>", Address, "</b><br/>",
      "Rent: $", `Rent Income`, "<br/>",
      "SqFt: ", `Square Footage`, "<br/>",
      "Efficiency: $", round(Rent_Per_SqFt, 2), "/sf"
    )
  )

# 2. Create Color Palette for Rent/SqFt
pal <- colorNumeric(palette = "RdYlGn", domain = map_data$Rent_Per_SqFt)

# 3. Generate Interactive Map
leaflet(map_data) %>%
  addProviderTiles(providers$CartoDB.Positron) %>%
  addCircleMarkers(
    lng = ~longitude,
    lat = ~latitude,
    color = ~pal(Rent_Per_SqFt),
    radius = 6,
    fillOpacity = 0.7,
    stroke = FALSE,
    popup = ~Popup_Text
  ) %>%
  addLegend("bottomright", pal = pal, values = ~Rent_Per_SqFt,
            title = "Rent/SqFt", opacity = 1)