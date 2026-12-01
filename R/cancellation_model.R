# Predict booking cancellations with logistic regression
# ------------------------------------------------------
# Input:  data/hotels_clean.csv (from R/prepare_data.R)
# Output: data/cancel_model.rds  (small model object for the dashboard)
#         data/model_results.rds (evaluation metrics and odds ratios)
#
# Run from the project folder:  Rscript R/cancellation_model.R

library(readr)
library(dplyr)

hotels <- read_csv("data/hotels_clean.csv", show_col_types = FALSE) %>%
  mutate(
    portugal = country == "PRT",   # local guests cancel much more often
    month    = factor(month, levels = month.name),
    across(c(hotel, deposit_type, market_segment, customer_type), as.factor),
    market_segment = relevel(market_segment, ref = "Direct"),
    deposit_type   = relevel(deposit_type, ref = "No Deposit")
  ) %>%
  filter(market_segment != "Undefined")

# Parking is left out on purpose: no booking that requested parking was ever
# cancelled, which makes the coefficient infinite ("perfect separation").
formula <- is_canceled ~ hotel + lead_time + deposit_type + market_segment +
  customer_type + previous_cancellations + is_repeated_guest +
  booking_changes + total_of_special_requests + adr + portugal + month + total_nights

# Probability cut-off for calling a booking "likely to cancel".
# 0.4 instead of 0.5 catches more real cancellations (higher recall),
# which matters more to a hotel than a few extra false alarms.
THRESHOLD <- 0.4

# 80/20 train/test split
set.seed(42)
test_rows <- sample(nrow(hotels), size = round(0.2 * nrow(hotels)))
train <- hotels[-test_rows, ]
test  <- hotels[test_rows, ]

model <- glm(formula, data = train, family = binomial)

# ---- Evaluate on the test set ----
prob <- predict(model, newdata = test, type = "response")
pred <- as.integer(prob >= THRESHOLD)
actual <- test$is_canceled

tp <- sum(pred == 1 & actual == 1); fp <- sum(pred == 1 & actual == 0)
fn <- sum(pred == 0 & actual == 1)

auc <- function(scores, labels) {               # rank-based ROC AUC
  r <- rank(scores); n1 <- sum(labels == 1); n0 <- sum(labels == 0)
  (sum(r[labels == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

metrics <- list(
  test_size = length(actual),
  threshold = THRESHOLD,
  baseline_accuracy = max(mean(actual), 1 - mean(actual)),
  accuracy  = mean(pred == actual),
  precision = tp / (tp + fp),
  recall    = tp / (tp + fn),
  roc_auc   = auc(prob, actual)
)
print(unlist(metrics))

# ---- Odds ratios (how much each factor changes the odds of cancelling) ----
odds <- tibble(term = names(coef(model)), estimate = coef(model),
               p_value = summary(model)$coefficients[, 4]) %>%
  filter(term != "(Intercept)") %>%
  mutate(odds_ratio = exp(estimate),
         label = term %>%
           sub("^hotel", "Hotel: ", .) %>%
           sub("^deposit_type", "Deposit: ", .) %>%
           sub("^market_segment", "Segment: ", .) %>%
           sub("^customer_type", "Customer: ", .) %>%
           sub("^month", "Arrival month: ", .) %>%
           recode(lead_time = "Lead time (+1 day)",
                  previous_cancellations = "Previous cancellations (+1)",
                  is_repeated_guest = "Repeat guest",
                  booking_changes = "Booking changes (+1)",
                  total_of_special_requests = "Special requests (+1)",
                  adr = "Daily rate (+1 EUR)",
                  portugalTRUE = "Guest from Portugal",
                  total_nights = "Length of stay (+1 night)"))

saveRDS(list(metrics = metrics, odds = odds), "data/model_results.rds")

# ---- Save a small version of the model (drop the stored training data) ----
small <- model
for (part in c("data", "model", "residuals", "fitted.values", "effects",
               "linear.predictors", "weights", "prior.weights", "y"))
  small[[part]] <- NULL
small$qr$qr <- NULL
attr(small$terms, ".Environment") <- globalenv()
environment(small$formula) <- globalenv()
small$call <- NULL
saveRDS(small, "data/cancel_model.rds")
cat("Saved data/cancel_model.rds and data/model_results.rds\n")
