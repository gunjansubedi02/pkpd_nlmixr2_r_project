# ============================================================
# Population PK modeling with nlmixr2
#
# This script fits the same structural model used in the Python
# notebook (one compartment, first order oral absorption, with
# body weight as an allometric covariate on clearance and volume)
# but uses FOCEI, a genuine nonlinear mixed effects estimation
# method, instead of the Standard Two-Stage approach used in
# Python. It is fit on the same simulated dataset so the two
# results can be compared directly.
#
# Input file expected: data/simulated_pk_data.csv
# (the same file produced by the Python notebook)
# ============================================================

library(nlmixr2)
library(dplyr)

# ------------------------------------------------------------
# 1. Read and reshape the data into NONMEM style format
#
# nlmixr2 expects one row per dosing event and one row per
# observation, with columns ID, TIME, AMT, EVID, DV, and CMT.
# The Python notebook's CSV only has observation rows, so a
# dosing row at TIME = 0 is added for each subject here.
# ------------------------------------------------------------

raw <- read.csv("data/simulated_pk_data.csv")

obs <- raw %>%
  transmute(
    ID = ID,
    TIME = TIME_H,
    AMT = 0,
    EVID = 0,
    DV = CONC_MG_L,
    CMT = 2,
    WT = WEIGHT_KG
  )

dose <- raw %>%
  distinct(ID, DOSE_MG, WEIGHT_KG) %>%
  transmute(
    ID = ID,
    TIME = 0,
    AMT = DOSE_MG,
    EVID = 1,
    DV = NA,
    CMT = 1,
    WT = WEIGHT_KG
  )

pk_data <- bind_rows(dose, obs) %>%
  arrange(ID, TIME, desc(EVID))

write.csv(pk_data, "data/nlmixr2_input_data.csv", row.names = FALSE)

# ------------------------------------------------------------
# 2. Define the structural model
#
# This is the same one compartment oral absorption model used
# in the Python notebook:
#   CL depends on weight with an allometric exponent of 0.75
#   V depends on weight with an allometric exponent of 1.0
#   between subject variability on CL, V, ka is log normal
#   residual error is combined proportional and additive
# ------------------------------------------------------------

one_cmt_oral <- function() {
  ini({
    tka <- log(1.0)     # typical ka, log scale
    tcl <- log(5.0)      # typical CL, log scale
    tv  <- log(50.0)     # typical V, log scale

    eta.ka ~ 0.16        # approx (0.4)^2, between subject variance
    eta.cl ~ 0.09        # approx (0.3)^2
    eta.v  ~ 0.0625       # approx (0.25)^2

    add.err  <- 0.05
    prop.err <- 0.12
  })
  model({
    ka <- exp(tka + eta.ka)
    cl <- exp(tcl + eta.cl) * (WT / 70) ^ 0.75
    v  <- exp(tv + eta.v) * (WT / 70)

    d/dt(depot)  <- -ka * depot
    d/dt(center) <- ka * depot - (cl / v) * center

    cp <- center / v
    cp ~ prop(prop.err) + add(add.err)
  })
}

# ------------------------------------------------------------
# 3. Fit the model using FOCEI
#
# FOCEI (first order conditional estimation with interaction)
# fits every subject simultaneously in one joint model, unlike
# the Standard Two-Stage approach used in the Python notebook.
# This typically takes a minute or two to run.
# ------------------------------------------------------------

fit <- nlmixr2(
  one_cmt_oral,
  data = pk_data,
  est = "focei",
  control = foceiControl(print = 5)
)

print(fit)

# ------------------------------------------------------------
# 4. Save parameter estimates
# ------------------------------------------------------------

param_table <- as.data.frame(fit$parFixed)
write.csv(param_table, "data/nlmixr2_population_estimates.csv", row.names = TRUE)

eta_table <- as.data.frame(fit$eta)
write.csv(eta_table, "data/nlmixr2_individual_etas.csv", row.names = FALSE)

# ------------------------------------------------------------
# 5. Goodness of fit diagnostics
#
# nlmixr2 provides a standard diagnostic panel out of the box:
# observed vs predicted, observed vs individual predicted,
# residuals vs time, and residuals vs predicted.
# ------------------------------------------------------------

png("figures/nlmixr2_gof_panel.png", width = 1000, height = 800, res = 120)
print(plot(fit))
dev.off()

# ------------------------------------------------------------
# 6. Visual predictive check
#
# nlmixr2 integrates with the vpc package for this. Install it
# once with install.packages("vpc") if not already available.
# ------------------------------------------------------------

library(vpc)

vpc_result <- vpc(
  sim = NULL,
  obs = pk_data %>% filter(EVID == 0),
  obs_cols = list(dv = "DV", idv = "TIME", id = "ID"),
  n = 200,
  bins = "jenks"
)

ggplot2::ggsave("figures/nlmixr2_vpc.png", plot = vpc_result, width = 8, height = 5)

# ------------------------------------------------------------
# 7. Compare against the Python Standard Two-Stage results
# ------------------------------------------------------------

sts_estimates <- read.csv("data/individual_parameter_estimates.csv")

cat("\nPopulation CL estimate, FOCEI (nlmixr2):", exp(fit$theta["tcl"]), "\n")
cat("Population CL estimate, Standard Two-Stage (Python):",
    exp(mean(log(sts_estimates$CL_EST))), "\n")

cat("\nDone. Outputs saved to data/ and figures/.\n")
