# Childhood Obesity in the United States, 1988–2018

An interactive **R Shiny** dashboard exploring how obesity among U.S. children and adolescents (ages 2–19) has changed over 30 years, and which groups are most affected.

## What it does

- **Pick an age group** (all children, 2–5, 6–11 or 12–19) and **a comparison** (sex, race and Hispanic origin, or family income).
- **Trend chart:** obesity rate over time for each group, with optional 95% confidence intervals.
- **Latest snapshot:** groups ranked by their 2015–2018 rate.
- **Summary sentence and table:** update automatically with each selection.

## Data

- **Source:** CDC National Center for Health Statistics (NCHS), *Health, United States*: “Obesity among children and adolescents aged 2–19 years, by selected characteristics.” Based on the National Health and Nutrition Examination Survey (NHANES). U.S. government data, public domain.
- **Size:** 840 rows: 10 survey periods (1988–1994 through 2015–2018) × 4 age groups × sex, race/Hispanic origin and poverty-level breakdowns.
- **Obesity definition:** BMI at or above the sex- and age-specific 95th percentile of the 2000 CDC growth charts.

## Data cleaning decisions

- **Missing estimates:** 167 rows have no estimate and are dropped: 144 the CDC marks `-` (data not available) and 23 it suppresses as `*`. Most are Asian children, who weren't reported separately before 2011–2014, and the combined "Hispanic, all races" groups in earlier periods.
- **Unreliable estimates:** the 39 remaining estimates the CDC flags `*` are kept, but drawn as hollow points and marked in the table.
- **Confidence intervals:** 95% intervals are computed from the standard error as estimate ± 1.96 × SE.
- **Overlapping periods:** several survey periods overlap (e.g. 1999–2002 and 2001–2004), so neighboring points aren't independent. The app notes this.

## How to run

1. Install [R](https://cran.r-project.org/) and [RStudio Desktop](https://posit.co/download/rstudio-desktop/).
2. In the R console, install the packages once:
   ```r
   install.packages(c("shiny", "ggplot2", "dplyr"))
   ```
3. Open `app.R` in RStudio and click **Run App**. RStudio runs it from this folder, so `data/childhood_obesity.csv` is found.

## Author

David May
