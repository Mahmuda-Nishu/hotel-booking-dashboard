# Prepare the hotel booking data for the dashboard
# --------------------------------------------------
# Source: "Hotel booking demand" (Antonio, Almeida & Nunes, 2019),
# also on Kaggle and in TidyTuesday (2020-02-11).
# Output: data/hotels_clean.csv
#
# Run from the project folder:  Rscript R/prepare_data.R

library(readr)
library(dplyr)

url <- "https://raw.githubusercontent.com/rfordatascience/tidytuesday/master/data/2020/2020-02-11/hotels.csv"
raw <- read_csv(url, show_col_types = FALSE)
cat("Raw bookings:", nrow(raw), "\n")

hotels <- raw %>%
  distinct() %>%                                   # remove duplicate records
  mutate(
    arrival_date = as.Date(paste(arrival_date_year, arrival_date_month,
                                 arrival_date_day_of_month), format = "%Y %B %d"),
    month        = factor(arrival_date_month, levels = month.name),
    total_nights = stays_in_weekend_nights + stays_in_week_nights,
    children     = coalesce(children, 0),
    guests       = adults + children + babies,
    party_type   = case_when(
      children + babies > 0 ~ "Family with kids",
      adults == 1           ~ "Solo traveler",
      adults == 2           ~ "Couple / two adults",
      TRUE                  ~ "Group of adults"
    ),
    # Revenue only counts stays that were not cancelled
    revenue      = if_else(is_canceled == 0, adr * total_nights, 0),
    has_parking  = required_car_parking_spaces > 0,
    room_changed = reserved_room_type != assigned_room_type
  ) %>%
  filter(guests > 0, adr >= 0, adr < 1000)          # drop empty bookings and clear data errors

dir.create("data", showWarnings = FALSE)
write_csv(
  hotels %>% select(hotel, is_canceled, lead_time, arrival_date, arrival_date_year, month,
                    arrival_date_week_number, total_nights, adults, children, babies, guests,
                    party_type, country, market_segment, distribution_channel, is_repeated_guest,
                    previous_cancellations, booking_changes, deposit_type, customer_type, adr,
                    revenue, reserved_room_type, assigned_room_type, room_changed,
                    required_car_parking_spaces, has_parking, total_of_special_requests),
  "data/hotels_clean.csv"
)
cat("Clean bookings saved:", nrow(hotels), "\n")
