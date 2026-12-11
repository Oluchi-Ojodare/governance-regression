# Perceived Governance: An Explanatory Regression

Final group project for BNAN 565 (University of Arizona, Tucson, Fall 2026). We built an explanatory multiple regression model of perceived governance across 182 countries.

**Research question:** Which country, government, civic, economic and migration characteristics explain differences in perceived governance between countries?

## Data

The response is each country's 2025 Corruption Perceptions Index (CPI) score, from 0 to 100, where higher means less perceived corruption. Scores range from 9 (Somalia, South Sudan) to 89 (Denmark), with a mean of 42.5 and a median of 39. There are no missing values.

There are 13 candidate predictors:

| Group | Variables |
|---|---|
| Civic and political | civic space score (0-100), Economist Democracy Index (0-10), Commonwealth membership |
| Economic | GDP per capita (PPP), government spending (% of GDP), price level index (USA = 100) |
| Demographic | population, population density |
| Migration | emigrants, female share of emigrants, passport fee (USD) |
| Categorical | FIFA region (6 groups), official language (5 groups) |

## Process

**1. Exploratory analysis.** For each predictor we looked at the summary statistics, 1.5 × IQR outliers, a scatterplot against governance and a Box-Tidwell test. GDP per capita, government spending, population, population density and emigrants were strongly right-skewed, so we log-transformed them. Civic space and democracy showed mild curvature, but we kept them unchanged so the coefficients stay easy to interpret. Large units were rescaled to thousands of USD, millions of people and thousands of emigrants.

**2. Full model.** All 13 predictors together give adjusted R² = 0.746. The GVIF^(1/(2·Df)) values are all below 2, so collinearity is not a concern, and the Breusch-Pagan test shows no constant-variance problem (p = 0.96). However, most of the predictors added little.

**3. Variable selection.** Since the goal is explanation, we used BIC as the main criterion and compared three methods:

| Method | Result |
|---|---|
| Stepwise BIC (both directions) | civic + log GDP + price level + region |
| Best subsets (`abess`, BIC) | the same four, plus official language |
| LASSO (`cv.glmnet`, 1-SE rule) | 6 nonzero terms, overlapping with the above |

A partial F test showed that adding language did not significantly improve the model (F = 1.74, p = 0.14), and BIC also favoured the smaller model (1395.4 vs 1408.9). We kept the four-predictor model. Democracy was dropped because it overlaps heavily with civic space (r = 0.74).

**4. Final model checks.**
- Collinearity: every GVIF^(1/(2·Df)) is 1.6 or lower.
- Constant variance: Breusch-Pagan p = 0.37, and the residuals show no funnel shape.
- Linearity: Box-Tidwell in the final model shows no significant curvature for civic space (p = 0.24) or price level (p = 0.054), and log GDP fixed the curve in GDP.
- Outliers: Rwanda (+3.57) and Bhutan (+3.30) have studentized residuals above 3, but neither is significant after the Bonferroni adjustment.
- Normality: the Q-Q plot shows mostly normal residuals with slightly heavy tails (Shapiro-Wilk p = 0.01), so the p-values should be read with some caution.

## Final model

```
governance ~ civic + log(GDP per capita) + pricelevel + region
```

| Term | Estimate | p-value |
|---|---|---|
| Civic space | 0.232 | < 0.001 |
| log GDP per capita ($K) | 8.504 | < 0.001 |
| Price level | 0.304 | < 0.001 |
| Region: CONCACAF (vs. CAF) | -12.410 | < 0.001 |
| Region: CONMEBOL (vs. CAF) | -13.245 | < 0.001 |
| Region: UEFA (vs. CAF) | -8.976 | 0.001 |
| Region: AFC (vs. CAF) | -2.225 | 0.347 |
| Region: OFC (vs. CAF) | -3.908 | 0.399 |

R² = 0.740, adjusted R² = 0.728, F(8, 173) = 61.5, p < 0.001. The residual standard error is 9.9 points, about half the 19.1-point standard deviation of governance scores.

## Findings

All of the following hold the other predictors constant:

- **Civic space** has the most direct link to policy. A 20-point increase in civic space is associated with a governance score about 4.6 points higher.
- **Wealth** is the strongest single predictor. A 1% increase in GDP per capita is associated with a score about 0.085 points higher, and doubling GDP per capita with a score about 5.9 points higher.
- **Price level:** each 1-point increase in the price level index is associated with a score 0.30 points higher. This reflects differences in economic conditions, not something a government can directly change.
- **Region:** once civic space and the economy are accounted for, countries in the Americas (CONCACAF, CONMEBOL) and Europe (UEFA) score lower than African (CAF) countries with similar characteristics. These are adjusted differences, not effects of geography.

**Application: Libya.** Libya scores 13 against a predicted 41.2, the largest negative residual in the model (-2.94). Its oil wealth raises GDP per capita without reflecting the strength of its institutions, and Libya also has the highest government spending in the data (102% of GDP). The model points to civic space as the most practical lever. Raising Libya's civic space score from 27 to 47 is associated with about a 4.6-point increase in its predicted governance score.

**Limitations.** These are associations, not causes. The model was selected and tested on the same 182 countries, and the residuals have slightly heavy tails.

## Files

- `governance_analysis.R`: the full analysis script (EDA, transformations, selection, diagnostics).
- `governance_output.txt`: console output from a full run.

The dataset (`Governance2026.csv`) was provided by the course and is not included here, but `governance_output.txt` shows every result the script produced. If you have the file, place it next to the script and run it in R with the `car`, `lmtest`, `abess` and `glmnet` packages. Figures are written to a `figures/` folder.

## Team and acknowledgements

This was a Group 6 team project with my teammates Gibran and Sadie. Thank you both for your work on it.
