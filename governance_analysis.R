##### BNAN 565 Fall 2026 Final Project #####
##### Explanatory regression of perceived governance (CPI 2025) #####
### Dataset: Governance2026.csv (182 countries, no missing values)
### Note: the data file names the female emigrant variable "fememg" (variable guide says "femeng").
### Graphs are saved as PNG files in a "figures" folder next to the data file.

### Packages used in class. Install once if needed:
# install.packages(c("car", "lmtest", "abess", "glmnet"))
library(car)      # boxTidwell, vif, qqPlot, outlierTest
library(lmtest)   # bptest
library(abess)    # best subsets with BIC
library(glmnet)   # LASSO with cross validation

##### 0. Read and prepare data #####
### Run from the Project folder, or pick the file when asked.
zfile <- "Governance2026.csv"
if (!file.exists(zfile)) zfile <- file.choose()
gov <- read.csv(zfile)
str(gov)
colSums(is.na(gov))   # check missing values (none)

### Rescale very large units so coefficients are readable.
gov$gdpK      <- gov$gdp / 1000          # GDP per capita, thousands of USD (PPP)
gov$popM      <- gov$pop / 1e6           # population, millions
gov$emigK     <- gov$emigrants / 1000    # emigrants, thousands

### Categorical variables as factors. Reference case = largest category.
table(gov$commonwealth)
table(gov$region)
table(gov$language)
gov$commonwealth <- factor(gov$commonwealth, levels = c(0, 1), labels = c("No", "Yes"))
gov$region   <- relevel(factor(gov$region), ref = "CAF")      # CAF has the most countries (54)
gov$language <- relevel(factor(gov$language), ref = "Other")  # Other has the most countries (76)

### Folder for graphs
figdir <- file.path(dirname(normalizePath(zfile)), "figures")
dir.create(figdir, showWarnings = FALSE)
savepng <- function(name) png(file.path(figdir, paste0(name, ".png")), width = 1600, height = 1200, res = 200)

### Helper: numeric outlier rule (1.5 * IQR fences) with country names
iqr_outliers <- function(x, names) {
  q <- quantile(x, c(0.25, 0.75))
  iqr <- q[2] - q[1]
  lo <- q[1] - 1.5 * iqr
  hi <- q[2] + 1.5 * iqr
  cat("Low cutoff:", round(lo, 3), "  High cutoff:", round(hi, 3), "\n")
  out <- which(x < lo | x > hi)
  if (length(out) == 0) cat("No numeric outliers\n") else
    print(data.frame(country = names[out], value = x[out])[order(-x[out]), ], row.names = FALSE)
  invisible(out)
}

##### 1. Exploratory analysis #####
### 1a. Response variable Y: governance (0 to 100, higher = less corruption)
summary(gov$governance)
sd(gov$governance)
iqr_outliers(gov$governance, gov$country)
savepng("01_governance_histogram")
hist(gov$governance, breaks = 15, col = "gray80",
     main = "Distribution of Perceived Governance (CPI 2025)",
     xlab = "Governance score (0-100)", ylab = "Number of countries")
dev.off()

### 1b. Continuous X variables: summary, outliers, scatterplot of Y vs X
xinfo <- list(
  civic        = "Civic space score (0-100)",
  democracy    = "Democracy Index 2024 (0-10)",
  gdpK         = "GDP per capita 2024 (thousands USD, PPP)",
  govspend     = "Government spending 2025 (% of GDP)",
  pricelevel   = "Price level index 2024 (USA = 100)",
  popM         = "Population 2024 (millions)",
  popdensity   = "Population density 2023 (people per sq km)",
  passportcost = "Passport fee (USD)",
  emigK        = "Emigrants 2024 (thousands)",
  fememg       = "Female share of emigrants (%)"
)

for (v in names(xinfo)) {
  cat("\n=====", v, "=====\n")
  print(summary(gov[[v]]))
  iqr_outliers(gov[[v]], gov$country)
  savepng(paste0("02_scatter_", v))
  plot(gov[[v]], gov$governance, pch = 16,
       xlab = xinfo[[v]], ylab = "Governance score (0-100)",
       main = paste("Governance vs", v))
  abline(lm(gov$governance ~ gov[[v]]), col = "red")
  dev.off()
}

### 1c. Categorical X variables: side-by-side boxplots
catinfo <- list(commonwealth = "Commonwealth member",
                region       = "FIFA region (reference = CAF)",
                language     = "Official language (reference = Other)")
for (v in names(catinfo)) {
  cat("\n=====", v, "=====\n")
  print(table(gov[[v]]))
  print(round(tapply(gov$governance, gov[[v]], median), 1))
  savepng(paste0("03_boxplot_", v))
  plot(gov[[v]], gov$governance, xlab = catinfo[[v]],
       ylab = "Governance score (0-100)", main = paste("Governance by", v))
  dev.off()
}

### 1d. Linearity: Box-Tidwell on each continuous X (all X values are positive).
### MLE lambda near 0 -> log, near 0.5 -> sqrt, near 1 -> no transform, near 2 -> square.
### Box-Tidwell does not converge for some variables; rely on the scatterplot there.
for (v in names(xinfo)) {
  cat("\n===== Box-Tidwell:", v, "=====\n")
  bt <- try(boxTidwell(as.formula(paste("governance ~", v)), data = gov), silent = TRUE)
  if (inherits(bt, "try-error")) cat("Box-Tidwell did not converge for", v, "- use the scatterplot\n") else print(bt)
}

### Transforms chosen from the scatterplots and Box-Tidwell results:
###   gdpK:       lambda about 0.55 (significant), strongly right skewed -> log
###   govspend:   lambda about -0.19 (significant) -> log
###   emigK:      lambda about 0.25 (significant), extremely right skewed -> log
###   popM:       extremely right skewed, Box-Tidwell does not converge -> log
###   popdensity: extremely right skewed with a few huge values (city states) -> log
###   civic, democracy: lambda above 1 but Y vs X plots look close to linear -> keep as is (rechecked in final model)
###   pricelevel, passportcost, fememg: no transform needed
gov$log.gdpK       <- log(gov$gdpK)
gov$log.govspend   <- log(gov$govspend)
gov$log.emigK      <- log(gov$emigK)
gov$log.popM       <- log(gov$popM)
gov$log.popdensity <- log(gov$popdensity)

### Scatterplots after transforming
tinfo <- list(log.gdpK = "log of GDP per capita (thousands USD)",
              log.govspend = "log of government spending (% of GDP)",
              log.emigK = "log of emigrants (thousands)",
              log.popM = "log of population (millions)",
              log.popdensity = "log of population density")
for (v in names(tinfo)) {
  savepng(paste0("04_scatter_", v))
  plot(gov[[v]], gov$governance, pch = 16, xlab = tinfo[[v]],
       ylab = "Governance score (0-100)", main = paste("Governance vs", v))
  abline(lm(gov$governance ~ gov[[v]]), col = "red")
  dev.off()
}

### 1e. Collinearity check: correlation matrix of Y and continuous X (as used in the model)
contvars <- c("governance", "civic", "democracy", "log.gdpK", "log.govspend", "pricelevel",
              "log.popM", "log.popdensity", "passportcost", "log.emigK", "fememg")
round(cor(gov[, contvars]), 2)
### Flag pairs of X variables with |r| > 0.8
zcor <- cor(gov[, contvars[-1]])
zcor[upper.tri(zcor, diag = TRUE)] <- NA
which(abs(zcor) > 0.8, arr.ind = TRUE)   # empty means no pair above 0.8

##### 2. Full model with all potential predictors #####
gov.form <- governance ~ civic + democracy + log.gdpK + log.govspend + pricelevel +
  log.popM + log.popdensity + passportcost + log.emigK + fememg +
  commonwealth + region + language
gov.full <- lm(gov.form, data = gov)
summary(gov.full)

### Collinearity: use GVIF^(1/(2*Df)); 2 to 2.9 moderate, 3 or more is a concern.
vif(gov.full)

### Constant variance: Breusch-Pagan (Koenker studentized version) against fitted values.
bptest(gov.full, varformula = ~ fitted(gov.full))

### Residual plot with studentized residuals
savepng("05_full_residuals")
plot(fitted(gov.full), rstudent(gov.full), pch = 16,
     xlab = "Fitted governance", ylab = "Studentized residuals",
     main = "Full model: studentized residuals vs fitted")
abline(h = c(-3, 0, 3), lty = c(2, 1, 2), col = c("red", "gray", "red"))
dev.off()

##### 3. Variable selection (BIC focus for an explanatory model) #####
n <- nrow(gov)
gov.null <- lm(governance ~ 1, data = gov)

### 3a. Bidirectional stepwise with BIC penalty k = log(n)
gov.stepbic <- step(gov.null, scope = list(lower = gov.null, upper = gov.full),
                    direction = "both", k = log(n))
summary(gov.stepbic)

### 3b. Best subsets with abess and BIC (factors kept together as groups)
gov.mf <- model.frame(gov.form, data = gov)
gov.mm <- model.matrix(gov.form, data = gov.mf)
gov.groupid <- attr(gov.mm, "assign")
gov.abess <- abess(
  x = gov.mm[, gov.groupid != 0],
  y = model.response(gov.mf),
  group.index = gov.groupid[gov.groupid != 0],
  family = "gaussian",
  tune.type = "bic")
print(gov.abess)   # BIC at each support size (support size counts groups)
coef(gov.abess, support.size = gov.abess$best.size)

### 3c. LASSO with 10-fold cross validation (standardized X)
set.seed(565)   # cross validation folds are random; fix the seed so results repeat
gov.lasso <- cv.glmnet(
  x = gov.mm[, gov.groupid != 0],
  y = model.response(gov.mf),
  family = "gaussian",
  standardize = TRUE)
print(gov.lasso)
coef(gov.lasso, s = "lambda.min")
coef(gov.lasso, s = "lambda.1se")
savepng("06_lasso_cv")
plot(gov.lasso)
dev.off()

##### 4. Candidate models from selection #####
### Candidate A: stepwise BIC result
gov.candA <- lm(governance ~ civic + log.gdpK + pricelevel + region, data = gov)
### Candidate B: abess BIC result (adds language)
gov.candB <- lm(governance ~ civic + log.gdpK + pricelevel + region + language, data = gov)

summary(gov.candA)
summary(gov.candB)
anova(gov.candA, gov.candB)   # partial F test for adding language
BIC(gov.candA, gov.candB)

##### 5. Final model and regression condition checks #####
### Set the final model here (change if your group chooses a different set).
gov.final <- gov.candA
summary(gov.final)
confint(gov.final)

### Collinearity
vif(gov.final)

### Linearity of continuous X inside the final model (Box-Tidwell with other predictors held)
boxTidwell(governance ~ civic + gdpK + pricelevel, other.x = ~ region, data = gov)

### Constant variance (Koenker Breusch-Pagan)
bptest(gov.final, varformula = ~ fitted(gov.final))

### Studentized residuals vs fitted: linearity, constant variance, regression outliers
gov.rstud <- rstudent(gov.final)
savepng("07_final_residuals")
plot(fitted(gov.final), gov.rstud, pch = 16,
     xlab = "Fitted governance", ylab = "Studentized residuals",
     main = "Final model: studentized residuals vs fitted")
abline(h = c(-3, 0, 3), lty = c(2, 1, 2), col = c("red", "gray", "red"))
dev.off()

### Studentized residuals vs each continuous X in the final model
for (v in c("civic", "log.gdpK", "pricelevel")) {
  savepng(paste0("08_final_resid_vs_", v))
  plot(gov[[v]], gov.rstud, pch = 16, xlab = v, ylab = "Studentized residuals",
       main = paste("Final model: studentized residuals vs", v))
  abline(h = 0, col = "gray")
  dev.off()
}

### Normality: Q-Q plot of studentized residuals and Shapiro-Wilk
savepng("09_final_qqplot")
qqPlot(gov.final, main = "Final model: Q-Q plot of studentized residuals",
       ylab = "Studentized residuals")
dev.off()
shapiro.test(gov.rstud)

### Regression outliers: studentized residuals beyond +/- 3 and Bonferroni test
data.frame(country = gov$country, rstudent = round(gov.rstud, 3))[abs(gov.rstud) > 3, ]
outlierTest(gov.final)

### Largest residuals for discussion
head(data.frame(country = gov$country, governance = gov$governance,
                fitted = round(fitted(gov.final), 1), rstudent = round(gov.rstud, 2))[
  order(-abs(gov.rstud)), ], 10)

##### 6. Numbers for coefficient interpretation #####
### log.gdpK coefficient / 100 = change in governance for a 1% increase in GDP per capita;
### coefficient * log(2) = change for a doubling of GDP per capita.
zb <- coef(gov.final)
zb["log.gdpK"] / 100
zb["log.gdpK"] * log(2)
