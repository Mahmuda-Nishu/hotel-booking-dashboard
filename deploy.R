# Deploy the dashboard to shinyapps.io (keeps the same live link)
# ----------------------------------------------------------------
# 1. Log in at https://www.shinyapps.io  ->  Account  ->  Tokens  ->  Show  ->  Show secret
# 2. Copy the setAccountInfo() line shown there and paste it below (only once).
#    Do NOT commit your token and secret to GitHub.
# 3. In RStudio, open this project folder and run this file.

# install.packages(c("rsconnect", "shiny", "shinydashboard", "plotly", "dplyr", "readr", "scales"))

library(rsconnect)

# rsconnect::setAccountInfo(name = "hotel-booking-dashboard", token = "PASTE", secret = "PASTE")

deployApp(
  appName  = "hotelDashboard",   # same name = same URL as before
  appFiles = c("app.R",
               "data/hotels_clean.csv",
               "data/cancel_model.rds",
               "data/model_results.rds"),
  forceUpdate = TRUE
)
