# Perceived Governance: An Explanatory Regression

Final group project for BNAN 565 (University of Arizona, Tucson, Fall 2026). We built an explanatory multiple regression model of perceived governance, measured by the Corruption Perceptions Index (CPI 2025), across 182 countries.

## Final model

```
governance ~ log(GDP per capita, $K) + pricelevel + civic + region
```

| Term | Estimate | p-value |
|---|---|---|
| log GDP per capita ($K) | 8.504 | < 0.001 |
| Price level | 0.304 | < 0.001 |
| Civic engagement | 0.232 | < 0.001 |
| Region (vs. CAF): CONCACAF | -12.410 | < 0.001 |
| Region (vs. CAF): CONMEBOL | -13.245 | < 0.001 |
| Region (vs. CAF): UEFA | -8.976 | 0.001 |
| Region (vs. CAF): AFC, OFC | not significant | |

R² = 0.740, adjusted R² = 0.728, residual SE = 9.95 on 173 df.

## Method

1. Exploratory analysis: distributions, outliers (1.5 × IQR), correlations, scatterplots.
2. Assumption checks: linearity (Box-Tidwell), multicollinearity (GVIF^(1/(2·Df))), constant variance (Koenker Breusch-Pagan), normality and outliers (studentized residuals, Q-Q plot).
3. Variable selection: stepwise BIC (`step(k = log(n))`), best subsets (`abess`, BIC), and LASSO (`cv.glmnet`).
4. Application: Libya scores 13 against a predicted 41.2, far below what its economy, price level, civic engagement and region would suggest.

## Files

- `governance_analysis.R`: the full analysis script.
- `governance_output.txt`: console output from a full run.

The dataset (`Governance2026.csv`) was provided by the course and is not included here, but `governance_output.txt` shows every result the script produced. If you have the file, place it next to the script and run it in R with the `car`, `lmtest`, `abess` and `glmnet` packages. Figures are written to a `figures/` folder.

## Team and acknowledgements

This was a Group 6 team project with my teammates Gibran and Saddie. Thank you both for your work on it.
