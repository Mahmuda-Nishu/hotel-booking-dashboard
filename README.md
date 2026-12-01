# Hotel Booking Analytics Dashboard (R Shiny)

**An interactive 7-page dashboard of 87,000+ hotel bookings, with a cancellation prediction model**

👉 **[Open the live dashboard](https://hotel-booking-dashboard.shinyapps.io/hotelDashboard/)**

<!-- Add screenshots after deploying: ![Overview](screenshots/overview.png) -->

## Business questions
- When is demand highest, and how far ahead do guests book?
- How many bookings are cancelled, which ones, and how much revenue is lost?
- Who are the guests, and what do they need (rooms, parking)?
- Can we **predict** which bookings are likely to cancel?

## Data
- [Hotel booking demand](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand) (Antonio, Almeida & Nunes, 2019): bookings for a city hotel and a resort hotel in Portugal, July 2015 to August 2017
- **87,228 bookings** after removing duplicates, empty bookings and clear data errors (`R/prepare_data.R`)

## Dashboard pages
| Page | What it shows |
|---|---|
| **Overview** | KPIs (bookings, cancellation rate, average daily rate, nights per stay), bookings by hotel, top countries |
| **Trends** | Bookings by month and week, and how far ahead guests book |
| **Cancellations** | Cancellation rate by lead time, deposit type, booking channel and special requests |
| **Revenue** | Price by month, revenue by customer type, and revenue lost to cancellations |
| **Guest Profile** | Party type, customer type, length of stay, new vs. repeat guests |
| **Room & Parking** | Room types, room changes, and parking requests |
| **Cancellation Model** | Model performance, the factors that drive cancellations, and a risk calculator |

Every page has **hotel-type and year filters** and an **insight box** that summarizes the key finding for the current selection.

## Key findings (all bookings)
- **27.5% of bookings are cancelled**, more often at the City Hotel (30.1%) than the Resort Hotel (23.5%).
- **August is the peak month**, with the most bookings (11,242) and the highest prices (about €147 per night vs. €67 in January).
- **Booking early means cancelling more:** 39.7% of bookings made over 6 months ahead are cancelled, vs. 8.4% of bookings made within a week.
- **Loyal guests show up:** repeat guests cancel 7.7% of the time vs. 28.3% for new guests.
- **Parking requests are the strongest "will arrive" signal:** none of the 7,306 bookings with a parking request was cancelled.
- Cancelled bookings represent about **€11.5 million** in planned revenue.

## Cancellation model
A **logistic regression** (`R/cancellation_model.R`) trained on 80% of bookings and tested on the other 20%:

| Metric (test set) | Value |
|---|---|
| ROC AUC | **0.79** |
| Accuracy | 76.3% (baseline: 72.4%) |
| Recall (cancellations caught) | 53.2% |
| Precision | 57.5% |

- The cut-off is **0.4 instead of 0.5**, so the model catches more real cancellations, which matters more to a hotel than a few extra false alarms.
- **Strongest factors:** non-refundable deposits (about 28× the odds, a known data quirk where these are often agency or group blocks), online travel agency bookings (4.4×) and guests from Portugal (4.0×) raise the odds of cancelling. Repeat guests (0.21×), each special request (0.49×) and booking changes (0.70×) lower them.
- Parking was left out of the model on purpose: because no booking with parking was ever cancelled, its effect cannot be estimated (perfect separation).

## Project structure
```
app.R                   Shiny dashboard
R/prepare_data.R        downloads and cleans the data  -> data/hotels_clean.csv
R/cancellation_model.R  trains and evaluates the model -> data/cancel_model.rds, data/model_results.rds
deploy.R                publishes the app to shinyapps.io
```

## How to run
```r
install.packages(c("shiny", "shinydashboard", "plotly", "dplyr", "readr", "scales"))
source("R/prepare_data.R")        # only needed to rebuild the data
source("R/cancellation_model.R")  # only needed to retrain the model
shiny::runApp()
```

## Tools
R · Shiny · shinydashboard · Plotly · dplyr · logistic regression (glm) · shinyapps.io

---
*Built by Mahmuda Akhter Nishu · [LinkedIn](https://www.linkedin.com/in/mahmuda-nishu)*
