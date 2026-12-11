# Childhood Obesity in the United States, 1988-2018
# An interactive Shiny dashboard built on CDC / NCHS data
# (Health, United States: obesity among children and adolescents aged 2-19).
#
# Same structure as a basic Shiny app:
#   1. Load and clean the data once, when the app starts
#   2. ui     = what the user sees (inputs and output placeholders)
#   3. server = how outputs are rebuilt whenever an input changes

library(shiny)
library(ggplot2)
library(dplyr)

# ---------------------------------------------------------------------------
# 1. LOAD AND CLEAN THE DATA
# ---------------------------------------------------------------------------
raw <- read.csv("data/childhood_obesity.csv", stringsAsFactors = FALSE)

# Shorter, readable group labels for charts
short_label <- function(x) {
  x <- sub("^Not Hispanic or Latino: White only$", "White (non-Hispanic)", x)
  x <- sub("^Not Hispanic or Latino: Black or African American only$", "Black (non-Hispanic)", x)
  x <- sub("^Not Hispanic or Latino: Asian only$", "Asian (non-Hispanic)", x)
  x <- sub("^Hispanic or Latino: Mexican: All races$", "Mexican American", x)
  x <- sub("^Hispanic or Latino: All races$", "Hispanic (all)", x)
  x <- sub("^Below 100%$", "Below poverty line", x)
  x <- sub("^100%-199%$", "1-2x poverty line", x)
  x <- sub("^200%-399%$", "2-4x poverty line", x)
  x <- sub("^400% or more$", "4x+ poverty line", x)
  x
}

# Survey periods in time order (several periods overlap, e.g. 1999-2002 and 2001-2004)
period_levels <- raw |> distinct(YEAR, YEAR_NUM) |> arrange(YEAR_NUM) |> pull(YEAR)

obesity <- raw |>
  filter(!is.na(ESTIMATE)) |>                         # "-" rows have no estimate: drop them
  mutate(
    period     = factor(YEAR, levels = period_levels),
    group      = short_label(STUB_LABEL),
    unreliable = FLAG == "*",                          # CDC flags these as statistically unreliable
    low        = pmax(ESTIMATE - 1.96 * SE, 0),        # 95% confidence interval
    high       = ESTIMATE + 1.96 * SE
  ) |>
  select(age = PANEL, breakdown = STUB_NAME, group, period, estimate = ESTIMATE, se = SE,
         low, high, unreliable)

age_choices <- c("All children (2-19)" = "2-19 years", "Ages 2-5" = "2-5 years",
                 "Ages 6-11" = "6-11 years", "Ages 12-19" = "12-19 years")

breakdown_choices <- c("Sex" = "Sex",
                       "Race and Hispanic origin" = "Race and Hispanic origin",
                       "Family income (poverty level)" = "Percent of poverty level")

latest_period  <- tail(period_levels, 1)
first_period   <- head(period_levels, 1)

# The overall rate for an age group: "Total" for 2-19, otherwise the "Age" row
overall_for <- function(age_group) {
  obesity |>
    filter(age == age_group,
           (age_group == "2-19 years" & breakdown == "Total") |
           (age_group != "2-19 years" & breakdown == "Age"))
}

# ---------------------------------------------------------------------------
# 2. USER INTERFACE (FRONTEND)
# ---------------------------------------------------------------------------
ui <- fluidPage(
  tags$head(tags$style(HTML("
    body { font-family: 'Segoe UI', Roboto, sans-serif; }
    .summary { font-size: 1.1em; background: #eef3ff; border-left: 4px solid #2563eb;
               padding: 12px 16px; border-radius: 6px; margin-bottom: 16px; }
    .note { color: #666; font-size: .85em; }
  "))),

  titlePanel("Childhood Obesity in the United States, 1988-2018"),

  sidebarLayout(
    sidebarPanel(
      selectInput("age_group", "Age group:", choices = age_choices),
      selectInput("breakdown", "Compare by:", choices = breakdown_choices),
      checkboxInput("show_ci", "Show 95% confidence intervals", value = TRUE),
      hr(),
      p(class = "note",
        "Source: CDC National Center for Health Statistics, NHANES, via Health, United States.",
        "Obesity = BMI at or above the 95th percentile of the CDC growth charts."),
      p(class = "note",
        "Hollow points are estimates the CDC flags as statistically unreliable.",
        "Survey periods overlap, so neighboring points share some of the same data.")
    ),

    mainPanel(
      div(class = "summary", textOutput("summary_text")),
      plotOutput("trend_plot", height = "380px"),
      plotOutput("latest_plot", height = "300px"),
      h4(paste("Latest estimates,", latest_period)),
      tableOutput("latest_table")
    )
  )
)

# ---------------------------------------------------------------------------
# 3. SERVER (BACKEND)
# ---------------------------------------------------------------------------
server <- function(input, output, session) {

  # Data for the current selections; every output below reuses it
  selected <- reactive({
    obesity |> filter(age == input$age_group, breakdown == input$breakdown)
  })

  output$summary_text <- renderText({
    overall <- overall_for(input$age_group)
    start   <- overall |> filter(period == first_period) |> pull(estimate)
    end     <- overall |> filter(period == latest_period) |> pull(estimate)

    latest  <- selected() |> filter(period == latest_period) |> arrange(desc(estimate))
    top     <- latest[1, ]
    bottom  <- latest[nrow(latest), ]

    who <- paste("children aged", sub(" years", "", input$age_group))
    pct <- function(x) sprintf("%.1f%%", x)

    paste0(
      "Obesity among ", who, " rose from ", pct(start), " in ", first_period,
      " to ", pct(end), " in ", latest_period,
      " (", sprintf("%+.1f", end - start), " percentage points). ",
      "In ", latest_period, ", the highest rate was ", top$group, " (", pct(top$estimate), ") ",
      "and the lowest was ", bottom$group, " (", pct(bottom$estimate), ")."
    )
  })

  output$trend_plot <- renderPlot({
    d <- selected()
    validate(need(nrow(d) > 0, "No data for this combination."))

    p <- ggplot(d, aes(x = period, y = estimate, color = group, group = group))
    if (input$show_ci) {
      p <- p + geom_ribbon(aes(ymin = low, ymax = high, fill = group), alpha = 0.12, color = NA)
    }
    p +
      geom_line(linewidth = 1.1) +
      geom_point(aes(shape = unreliable), size = 2.8, fill = "white", stroke = 1.2) +
      scale_shape_manual(values = c(`FALSE` = 16, `TRUE` = 21), guide = "none") +
      scale_y_continuous(labels = function(x) paste0(x, "%"), limits = c(0, NA)) +
      scale_color_brewer(palette = "Dark2") +
      scale_fill_brewer(palette = "Dark2") +
      guides(color = guide_legend(nrow = 2), fill = guide_legend(nrow = 2)) +
      labs(title = paste("Obesity rate over time, by", names(breakdown_choices)[breakdown_choices == input$breakdown]),
           x = "Survey period", y = "Children with obesity", color = NULL, fill = NULL) +
      theme_minimal(base_size = 14) +
      theme(legend.position = "bottom", axis.text.x = element_text(angle = 35, hjust = 1),
            plot.title = element_text(face = "bold"))
  })

  output$latest_plot <- renderPlot({
    d <- selected() |> filter(period == latest_period)
    validate(need(nrow(d) > 0, "No data for the latest period."))

    p <- ggplot(d, aes(x = reorder(group, estimate), y = estimate, fill = group)) +
      geom_col(width = 0.65, show.legend = FALSE)
    if (input$show_ci) {
      p <- p + geom_errorbar(aes(ymin = low, ymax = high), width = 0.2, color = "grey30")
    }
    p +
      geom_text(aes(label = sprintf("%.1f%%", estimate)), hjust = 1.2, size = 4.5,
                color = "white", fontface = "bold") +
      scale_fill_brewer(palette = "Dark2") +
      coord_flip() +
      scale_y_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.05))) +
      labs(title = paste("Who is most affected now?", latest_period), x = NULL, y = "Children with obesity") +
      theme_minimal(base_size = 14) +
      theme(plot.title = element_text(face = "bold"))
  })

  output$latest_table <- renderTable({
    selected() |>
      filter(period == latest_period) |>
      arrange(desc(estimate)) |>
      transmute(Group = group,
                `Obesity rate (%)` = estimate,
                `95% CI` = sprintf("%.1f - %.1f", low, high),
                `Reliable?` = ifelse(unreliable, "Flagged", "Yes"))
  }, digits = 1)
}

shinyApp(ui = ui, server = server)
