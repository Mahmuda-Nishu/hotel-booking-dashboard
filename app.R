# Hotel Booking Analytics Dashboard (R Shiny)
# --------------------------------------------
# Data:  data/hotels_clean.csv   (created by R/prepare_data.R)
# Model: data/cancel_model.rds   (created by R/cancellation_model.R)
#
# Run locally:  shiny::runApp()

library(shiny)
library(shinydashboard)
library(plotly)
library(dplyr)
library(readr)
library(scales)

# ---- Data -----------------------------------------------------------------
hotels <- read_csv("data/hotels_clean.csv", show_col_types = FALSE) %>%
  mutate(month = factor(month, levels = month.name))
model   <- readRDS("data/cancel_model.rds")
results <- readRDS("data/model_results.rds")

BLUE   <- "#2b6cb0"
ORANGE <- "#dd6b20"
HOTEL_COLORS <- c("City Hotel" = BLUE, "Resort Hotel" = ORANGE)

# Shared chart style: one title (on the box), clean axes, no clutter
tidy_plot <- function(p, x = "", y = "", ...) {
  p %>% layout(xaxis = list(title = x), yaxis = list(title = y),
               margin = list(t = 10), hovermode = "closest", ...) %>%
    config(displayModeBar = FALSE)
}

insight <- function(...) {
  div(class = "insight", icon("lightbulb"), HTML(paste0(...)))
}

# ---- UI --------------------------------------------------------------------
ui <- dashboardPage(
  skin = "blue",
  dashboardHeader(title = "Hotel Booking Analytics"),

  dashboardSidebar(
    sidebarMenu(
      menuItem("Overview",           tabName = "overview",      icon = icon("gauge")),
      menuItem("Trends",             tabName = "trends",        icon = icon("chart-line")),
      menuItem("Cancellations",      tabName = "cancellations", icon = icon("circle-xmark")),
      menuItem("Revenue",            tabName = "revenue",       icon = icon("dollar-sign")),
      menuItem("Guest Profile",      tabName = "guests",        icon = icon("users")),
      menuItem("Room & Parking",     tabName = "rooms",         icon = icon("bed")),
      menuItem("Cancellation Model", tabName = "model",         icon = icon("brain"))
    ),
    hr(),
    checkboxGroupInput("hotel_filter", "Hotel type",
                       choices = c("City Hotel", "Resort Hotel"),
                       selected = c("City Hotel", "Resort Hotel")),
    selectInput("year_filter", "Arrival year",
                choices = c("All years", "2015 (Jul-Dec)" = "2015", "2016",
                            "2017 (Jan-Aug)" = "2017")),
    div(style = "padding: 10px 15px; font-size: 12px; color: #b8c7ce;",
        "Data: 87K hotel bookings, Portugal, Jul 2015 - Aug 2017.", br(), br(),
        "Built by Mahmuda Akhter Nishu", br(),
        a("LinkedIn", href = "https://www.linkedin.com/in/mahmuda-nishu", target = "_blank"),
        " · ",
        a("GitHub", href = "https://github.com/Mahmuda-Nishu/hotel-booking-dashboard", target = "_blank"))
  ),

  dashboardBody(
    tags$head(tags$style(HTML("
      .insight { background: #ebf4ff; border-left: 4px solid #2b6cb0; padding: 10px 14px;
                 margin-bottom: 15px; font-size: 15px; }
      .insight .fa { color: #2b6cb0; margin-right: 6px; }
      .small-box h3 { font-size: 30px; }
    "))),

    tabItems(
      # ---- Overview ----
      tabItem("overview",
        fluidRow(valueBoxOutput("kpi_bookings", 3), valueBoxOutput("kpi_cancel", 3),
                 valueBoxOutput("kpi_adr", 3), valueBoxOutput("kpi_nights", 3)),
        uiOutput("insight_overview"),
        fluidRow(
          box(title = "Bookings and cancellations by hotel", width = 6, plotlyOutput("hotel_split", height = 320)),
          box(title = "Top 10 guest countries", width = 6, plotlyOutput("countries", height = 320))
        )
      ),

      # ---- Trends ----
      tabItem("trends",
        uiOutput("insight_trends"),
        fluidRow(
          box(title = "Bookings by arrival month", width = 6, plotlyOutput("monthly", height = 320)),
          box(title = "Bookings by week of the year", width = 6, plotlyOutput("weekly", height = 320))
        ),
        fluidRow(
          box(title = "How far ahead guests book (lead time)", width = 12,
              plotlyOutput("lead_time", height = 320),
              p("Bookings made more than a year ahead are grouped in the last bar.",
                style = "color: #666; font-size: 12px;"))
        )
      ),

      # ---- Cancellations ----
      tabItem("cancellations",
        uiOutput("insight_cancel"),
        fluidRow(
          box(title = "Cancellation rate by lead time", width = 6, plotlyOutput("cancel_lead", height = 320)),
          box(title = "Cancellation rate by deposit type", width = 6, plotlyOutput("cancel_deposit", height = 320))
        ),
        fluidRow(
          box(title = "Cancellation rate by booking channel (market segment)", width = 6,
              plotlyOutput("cancel_segment", height = 320)),
          box(title = "Cancellation rate by number of special requests", width = 6,
              plotlyOutput("cancel_requests", height = 320))
        )
      ),

      # ---- Revenue ----
      tabItem("revenue",
        uiOutput("insight_revenue"),
        fluidRow(
          box(title = "Average daily rate by month (EUR)", width = 6, plotlyOutput("adr_month", height = 320)),
          box(title = "Revenue from completed stays by customer type (EUR)", width = 6,
              plotlyOutput("revenue_customer", height = 320))
        ),
        fluidRow(
          box(title = "Revenue lost to cancellations (estimated, EUR)", width = 12,
              plotlyOutput("revenue_lost", height = 280))
        )
      ),

      # ---- Guest Profile ----
      tabItem("guests",
        uiOutput("insight_guests"),
        fluidRow(
          box(title = "Who travels (party type)", width = 6, plotlyOutput("party", height = 320)),
          box(title = "Customer type", width = 6, plotlyOutput("customer_type", height = 320))
        ),
        fluidRow(
          box(title = "Length of stay (nights)", width = 6, plotlyOutput("nights", height = 300)),
          box(title = "New vs. repeat guests: cancellation rate", width = 6, plotlyOutput("repeat_guests", height = 300))
        )
      ),

      # ---- Room & Parking ----
      tabItem("rooms",
        uiOutput("insight_rooms"),
        fluidRow(
          box(title = "Bookings by reserved room type", width = 6, plotlyOutput("room_types", height = 320)),
          box(title = "Guests who got a different room than reserved", width = 6, plotlyOutput("room_changed", height = 320))
        ),
        fluidRow(
          box(title = "Parking requests and cancellations", width = 12, plotlyOutput("parking", height = 280))
        )
      ),

      # ---- Cancellation Model ----
      tabItem("model",
        insight("A <b>logistic regression</b> model predicts whether a booking will be cancelled. ",
                "It was trained on 80% of bookings and tested on the other 20%. ",
                "These results use all bookings and do not change with the sidebar filters."),
        fluidRow(valueBoxOutput("m_auc", 3), valueBoxOutput("m_acc", 3),
                 valueBoxOutput("m_recall", 3), valueBoxOutput("m_precision", 3)),
        fluidRow(
          box(title = "What raises or lowers the odds of cancelling (odds ratios)", width = 7,
              plotlyOutput("odds", height = 460),
              p("Odds ratio above 1 = more likely to cancel; below 1 = less likely. ",
                "Shows the 12 strongest factors; all are statistically significant.",
                style = "color: #666; font-size: 12px;")),
          box(title = "Try it: cancellation risk calculator", width = 5,
              selectInput("p_hotel", "Hotel", c("City Hotel", "Resort Hotel")),
              sliderInput("p_lead", "Days booked in advance", 0, 365, 60),
              selectInput("p_deposit", "Deposit", c("No Deposit", "Non Refund", "Refundable")),
              selectInput("p_segment", "Booking channel",
                          c("Online TA", "Offline TA/TO", "Direct", "Groups", "Corporate",
                            "Complementary", "Aviation")),
              fluidRow(
                column(6, numericInput("p_requests", "Special requests", 0, 0, 5)),
                column(6, numericInput("p_nights", "Nights", 3, 1, 30))
              ),
              fluidRow(
                column(6, checkboxInput("p_portugal", "Guest from Portugal", FALSE)),
                column(6, checkboxInput("p_repeat", "Repeat guest", FALSE))
              ),
              uiOutput("risk"))
        )
      )
    )
  )
)

# ---- Server ---------------------------------------------------------------
server <- function(input, output, session) {

  data <- reactive({
    d <- hotels %>% filter(hotel %in% input$hotel_filter)
    if (input$year_filter != "All years") d <- d %>% filter(arrival_date_year == as.integer(input$year_filter))
    validate(need(nrow(d) > 0, "No bookings match the selected filters."))
    d
  })
  stays <- reactive(data() %>% filter(is_canceled == 0))

  # ---- Overview ----
  output$kpi_bookings <- renderValueBox(valueBox(comma(nrow(data())), "Bookings", icon = icon("calendar-check"), color = "blue"))
  output$kpi_cancel   <- renderValueBox(valueBox(percent(mean(data()$is_canceled), 0.1), "Cancelled", icon = icon("circle-xmark"), color = "red"))
  output$kpi_adr      <- renderValueBox(valueBox(paste0("EUR ", round(mean(stays()$adr))), "Average daily rate", icon = icon("euro-sign"), color = "green"))
  output$kpi_nights   <- renderValueBox(valueBox(round(mean(stays()$total_nights), 1), "Average nights per stay", icon = icon("moon"), color = "purple"))

  output$insight_overview <- renderUI({
    d <- data(); by_hotel <- d %>% group_by(hotel) %>% summarise(rate = mean(is_canceled))
    top <- d %>% count(country, sort = TRUE) %>% slice(1)
    insight("<b>", percent(mean(d$is_canceled), 1), "</b> of bookings are cancelled. ",
            if (nrow(by_hotel) == 2) paste0("The City Hotel cancels more often (", percent(by_hotel$rate[1], 1),
                                            " vs. ", percent(by_hotel$rate[2], 1), " for the Resort Hotel). ") else "",
            "Most guests come from <b>", top$country, "</b> (", percent(top$n / nrow(d), 1), " of bookings).")
  })

  output$hotel_split <- renderPlotly({
    d <- data() %>% mutate(status = if_else(is_canceled == 1, "Cancelled", "Stayed")) %>% count(hotel, status)
    plot_ly(d, x = ~hotel, y = ~n, color = ~status, type = "bar",
            colors = c("Cancelled" = "#e53e3e", "Stayed" = BLUE)) %>%
      tidy_plot(y = "Bookings", barmode = "stack", legend = list(orientation = "h", y = 1.1))
  })

  output$countries <- renderPlotly({
    d <- data() %>% count(country, sort = TRUE) %>% slice(1:10) %>% mutate(country = reorder(country, n))
    plot_ly(d, x = ~n, y = ~country, type = "bar", orientation = "h", marker = list(color = BLUE)) %>%
      tidy_plot(x = "Bookings")
  })

  # ---- Trends ----
  output$insight_trends <- renderUI({
    m <- data() %>% count(month) %>% arrange(desc(n))
    early <- mean(data()$lead_time <= 30)
    insight("The busiest arrival month is <b>", m$month[1], "</b> (", comma(m$n[1]), " bookings); the quietest is <b>",
            m$month[nrow(m)], "</b>. Only <b>", percent(early, 1), "</b> of bookings are made within 30 days of arrival, ",
            "so most demand is known weeks ahead.")
  })

  output$monthly <- renderPlotly({
    d <- data() %>% count(month)
    plot_ly(d, x = ~month, y = ~n, type = "bar", marker = list(color = BLUE)) %>% tidy_plot(y = "Bookings")
  })

  output$weekly <- renderPlotly({
    d <- data() %>% count(arrival_date_week_number)
    plot_ly(d, x = ~arrival_date_week_number, y = ~n, type = "scatter", mode = "lines+markers",
            line = list(color = BLUE), marker = list(size = 4)) %>%
      tidy_plot(x = "Week of the year", y = "Bookings")
  })

  output$lead_time <- renderPlotly({
    d <- data() %>% mutate(lead_capped = pmin(lead_time, 365))
    plot_ly(d, x = ~lead_capped, type = "histogram", xbins = list(start = 0, end = 380, size = 15),
            marker = list(color = BLUE, line = list(color = "white", width = 1))) %>%
      tidy_plot(x = "Days between booking and arrival (15-day groups)", y = "Bookings", bargap = 0.05)
  })

  # ---- Cancellations ----
  rate_bar <- function(d, x_lab = "", color = "#e53e3e") {
    plot_ly(d, x = ~group, y = ~rate, type = "bar", marker = list(color = color),
            text = ~percent(rate, 1), textposition = "outside",
            hovertext = ~paste0(comma(n), " bookings"), hoverinfo = "text") %>%
      tidy_plot(x = x_lab, y = "Cancellation rate", yaxis2 = NULL) %>%
      layout(yaxis = list(tickformat = ".0%", range = c(0, max(d$rate) * 1.2)))
  }

  output$insight_cancel <- renderUI({
    d <- data()
    short <- mean(d$is_canceled[d$lead_time <= 7]); long <- mean(d$is_canceled[d$lead_time > 180])
    nonref <- d %>% filter(deposit_type == "Non Refund")
    insight("Bookings made <b>more than 6 months ahead cancel ", percent(long, 1), "</b> of the time, vs. only ",
            percent(short, 1), " for last-week bookings. ",
            if (nrow(nonref) > 30) paste0("Surprisingly, <b>non-refundable</b> bookings cancel ", percent(mean(nonref$is_canceled), 1),
                                         " of the time, a known quirk of this dataset (often agency or group bookings). ") else "",
            "Each special request lowers the chance of cancelling: guests who ask for something plan to come.")
  })

  output$cancel_lead <- renderPlotly({
    d <- data() %>%
      mutate(group = cut(lead_time, c(-1, 7, 30, 90, 180, 365, Inf),
                         labels = c("0-7 days", "8-30", "31-90", "91-180", "181-365", "365+"))) %>%
      group_by(group) %>% summarise(rate = mean(is_canceled), n = n())
    rate_bar(d, "Days booked in advance")
  })

  output$cancel_deposit <- renderPlotly({
    d <- data() %>% group_by(group = deposit_type) %>% summarise(rate = mean(is_canceled), n = n())
    rate_bar(d)
  })

  output$cancel_segment <- renderPlotly({
    d <- data() %>% filter(market_segment != "Undefined") %>%
      group_by(group = market_segment) %>% summarise(rate = mean(is_canceled), n = n()) %>%
      filter(n >= 50) %>% arrange(desc(rate)) %>% mutate(group = factor(group, levels = group))
    rate_bar(d)
  })

  output$cancel_requests <- renderPlotly({
    d <- data() %>% mutate(group = factor(pmin(total_of_special_requests, 3), labels = c("0", "1", "2", "3+"))) %>%
      group_by(group) %>% summarise(rate = mean(is_canceled), n = n())
    rate_bar(d, "Special requests")
  })

  # ---- Revenue ----
  output$insight_revenue <- renderUI({
    s <- stays(); m <- s %>% group_by(month) %>% summarise(adr = mean(adr)) %>% arrange(desc(adr))
    lost <- sum(data()$adr[data()$is_canceled == 1] * data()$total_nights[data()$is_canceled == 1])
    insight("Prices peak in <b>", m$month[1], "</b> (about &euro;", round(m$adr[1]), " per night) and are lowest in <b>",
            m$month[nrow(m)], "</b> (&euro;", round(m$adr[nrow(m)]), "). Cancelled bookings represent about <b>&euro;",
            comma(round(lost / 1e6, 1), accuracy = 0.1), " million</b> in planned revenue, which is why predicting cancellations matters.")
  })

  output$adr_month <- renderPlotly({
    d <- stays() %>% group_by(month, hotel) %>% summarise(adr = mean(adr), .groups = "drop")
    plot_ly(d, x = ~month, y = ~adr, color = ~hotel, colors = HOTEL_COLORS, type = "scatter", mode = "lines+markers") %>%
      tidy_plot(y = "EUR per night", legend = list(orientation = "h", y = 1.1))
  })

  output$revenue_customer <- renderPlotly({
    d <- stays() %>% group_by(customer_type) %>% summarise(revenue = sum(revenue)) %>%
      mutate(customer_type = reorder(customer_type, revenue))
    plot_ly(d, x = ~revenue, y = ~customer_type, type = "bar", orientation = "h", marker = list(color = "#38a169")) %>%
      tidy_plot(x = "EUR")
  })

  output$revenue_lost <- renderPlotly({
    d <- data() %>% mutate(value = adr * total_nights) %>%
      group_by(month, status = if_else(is_canceled == 1, "Lost to cancellations", "Earned")) %>%
      summarise(value = sum(value), .groups = "drop")
    plot_ly(d, x = ~month, y = ~value, color = ~status, type = "bar",
            colors = c("Earned" = "#38a169", "Lost to cancellations" = "#e53e3e")) %>%
      tidy_plot(y = "EUR", barmode = "stack", legend = list(orientation = "h", y = 1.15))
  })

  # ---- Guest Profile ----
  output$insight_guests <- renderUI({
    d <- data(); p <- d %>% count(party_type, sort = TRUE)
    rep_rate <- mean(d$is_canceled[d$is_repeated_guest == 1]); new_rate <- mean(d$is_canceled[d$is_repeated_guest == 0])
    insight("The most common guests are <b>", tolower(p$party_type[1]), "</b> (", percent(p$n[1] / nrow(d), 1),
            "). Repeat guests are loyal: they cancel only <b>", percent(rep_rate, 1), "</b> of the time vs. ",
            percent(new_rate, 1), " for new guests, yet only ", percent(mean(d$is_repeated_guest), 1), " of guests return.")
  })

  output$party <- renderPlotly({
    d <- data() %>% count(party_type) %>% mutate(party_type = reorder(party_type, n))
    plot_ly(d, x = ~n, y = ~party_type, type = "bar", orientation = "h", marker = list(color = BLUE)) %>% tidy_plot(x = "Bookings")
  })

  output$customer_type <- renderPlotly({
    d <- data() %>% count(customer_type) %>% mutate(customer_type = reorder(customer_type, n))
    plot_ly(d, x = ~n, y = ~customer_type, type = "bar", orientation = "h", marker = list(color = BLUE)) %>% tidy_plot(x = "Bookings")
  })

  output$nights <- renderPlotly({
    d <- stays() %>% mutate(n_cap = pmin(total_nights, 14)) %>% count(n_cap)
    plot_ly(d, x = ~n_cap, y = ~n, type = "bar", marker = list(color = BLUE)) %>%
      tidy_plot(x = "Nights (14 = 14 or more)", y = "Stays")
  })

  output$repeat_guests <- renderPlotly({
    d <- data() %>% group_by(group = if_else(is_repeated_guest == 1, "Repeat guest", "New guest")) %>%
      summarise(rate = mean(is_canceled), n = n())
    rate_bar(d)
  })

  # ---- Room & Parking ----
  output$insight_rooms <- renderUI({
    d <- data(); s <- stays()
    top_room <- d %>% count(reserved_room_type, sort = TRUE) %>% slice(1)
    park_rate <- mean(d$is_canceled[d$has_parking])
    insight("Room type <b>", top_room$reserved_room_type, "</b> is the most booked (", percent(top_room$n / nrow(d), 1),
            " of bookings). <b>", percent(mean(s$room_changed), 1),
            "</b> of guests who stayed got a different room than they reserved. ",
            "Guests who request parking <b>", if (park_rate == 0) "never cancel" else "rarely cancel",
            "</b> (", percent(park_rate, 0.1), " cancellation rate): a strong signal that they will arrive.")
  })

  output$room_types <- renderPlotly({
    d <- data() %>% count(reserved_room_type)
    plot_ly(d, x = ~reserved_room_type, y = ~n, type = "bar", marker = list(color = BLUE)) %>%
      tidy_plot(x = "Reserved room type", y = "Bookings")
  })

  output$room_changed <- renderPlotly({
    d <- stays() %>% count(hotel, room_changed) %>% group_by(hotel) %>% mutate(share = n / sum(n)) %>%
      filter(room_changed)
    plot_ly(d, x = ~hotel, y = ~share, type = "bar", marker = list(color = ORANGE),
            text = ~percent(share, 1), textposition = "outside") %>%
      tidy_plot(y = "Share of stays") %>% layout(yaxis = list(tickformat = ".0%", range = c(0, max(d$share) * 1.3)))
  })

  output$parking <- renderPlotly({
    d <- data() %>% group_by(group = if_else(has_parking, "Requested parking", "No parking")) %>%
      summarise(rate = mean(is_canceled), n = n())
    rate_bar(d, color = c("#e53e3e", "#38a169")) %>%
      layout(annotations = list(list(x = 1, y = max(d$rate) * 0.5, showarrow = FALSE,
                                     text = paste0(comma(d$n[d$group == "Requested parking"]), " bookings"))))
  })

  # ---- Cancellation Model ----
  m <- results$metrics
  output$m_auc       <- renderValueBox(valueBox(round(m$roc_auc, 2), "ROC AUC (test set)", icon = icon("chart-area"), color = "blue"))
  output$m_acc       <- renderValueBox(valueBox(percent(m$accuracy, 0.1), paste0("Accuracy (baseline ", percent(m$baseline_accuracy, 1), ")"), icon = icon("bullseye"), color = "green"))
  output$m_recall    <- renderValueBox(valueBox(percent(m$recall, 1), "Cancellations caught (recall)", icon = icon("magnifying-glass"), color = "orange"))
  output$m_precision <- renderValueBox(valueBox(percent(m$precision, 1), "Flagged bookings that cancel", icon = icon("flag"), color = "red"))

  output$odds <- renderPlotly({
    d <- results$odds %>% filter(p_value < 0.05) %>% arrange(desc(abs(log(odds_ratio)))) %>% slice(1:12) %>%
      mutate(label = reorder(label, odds_ratio), color = if_else(odds_ratio > 1, "#e53e3e", "#38a169"))
    plot_ly(d, x = ~odds_ratio, y = ~label, type = "bar", orientation = "h", marker = list(color = ~color),
            hovertext = ~paste0("Odds ratio: ", round(odds_ratio, 2)), hoverinfo = "text") %>%
      tidy_plot(x = "Odds ratio (log scale)") %>%
      layout(xaxis = list(type = "log"),
             shapes = list(list(type = "line", x0 = 1, x1 = 1, y0 = -0.5, y1 = nrow(d) - 0.5,
                                line = list(dash = "dot", color = "gray"))))
  })

  output$risk <- renderUI({
    new <- data.frame(
      hotel = input$p_hotel, lead_time = input$p_lead, deposit_type = input$p_deposit,
      market_segment = input$p_segment, customer_type = "Transient", previous_cancellations = 0,
      is_repeated_guest = as.integer(input$p_repeat), booking_changes = 0,
      total_of_special_requests = input$p_requests, adr = 100, portugal = input$p_portugal,
      month = factor("July", levels = month.name), total_nights = input$p_nights
    )
    p <- predict(model, newdata = new, type = "response")
    level <- if (p >= m$threshold) "High risk" else "Low risk"
    col <- if (p >= m$threshold) "#e53e3e" else "#38a169"
    div(style = paste0("text-align:center; padding:12px; border-radius:6px; background:", col, "; color:white;"),
        h3(if (p < 0.01) "<1%" else percent(p, 1), style = "margin:0;"), strong(level, " of cancellation"),
        div(style = "font-size:11px; margin-top:4px;",
            "Assumes a transient guest, EUR 100 per night, July arrival. High risk = ", percent(m$threshold), " or more."))
  })
}

shinyApp(ui, server)
