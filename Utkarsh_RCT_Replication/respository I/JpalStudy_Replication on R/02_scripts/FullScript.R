library(haven)
teacher_dta <- read_dta("01_data/Teacher_Competency.dta")
student_data <- read_dta("01_data/Teacher_Competency_and_Individual_Student_Score.dta")
head(teacher_dta)
head(student_data)
library(dplyr)
glimpse(teacher_dta)
glimpse(student_data)
sum(is.na(teacher_dta$teacher_id))
sum(is.na(student_data$teacher_id))
sum(duplicated(teacher_dta$teacher_id))
length(unique(student_data$teacher_id))
head(unique(teacher_dta$teacher_id), 20)
head(unique(student_data$teacher_id), 20)
teacher_clean <- teacher_dta[teacher_dta$teacher_id != "",]
unique(teacher_clean$teacher_id)
table(teacher_clean$teacher_id)
names(teacher_clean)
library(dplyr)
teacher_clean |>
  group_by(teacher_id) |>
  summarise(unique_rows = n_distinct(across(everything())))
teacher_final <- teacher_clean |>
distinct(teacher_id, .keep_all = TRUE)
nrow(teacher_final)
glimpse(student_data)
table(student_data$teacher_id)
merged_data <- student_data |> left_join(teacher_final, by = c("teacher_id", "school_id"))
nrow(merged_data)
glimpse(merged_data)
names(merged_data)[grepl("\\.x$|\\.y$", names(merged_data))]
table(merged_data$treatment.x == merged_data$treatment.y)
table(student_data$treatment, student_data$school_id)
table(teacher_final$treatment, teacher_final$school_id)
merged_data <- merged_data |> dplyr::select(-dplyr::ends_with(".y"))
merged_data <- merged_data |> dplyr::rename(    treatment = treatment.x,standard_utkarsh = standard_utkarsh.x, flexible_utkarsh = flexible_utkarsh.x, stratum = stratum.x)
colSums(is.na(merged_data))
merged_data$outcome <- merged_data$el_irt_wgt_std_
merged_data$baseline <- merged_data$bl_irt_wgt_std_
merged_data$treat_indicator <- ifelse(merged_data$treatment == 1, 1, 0)

merged_data |> dplyr::group_by(treat_indicator) |>
dplyr::summarise(
 n = dplyr::n(),
mean_outcome = mean(outcome, na.rm = TRUE),
sd_outcome = sd(outcome, na.rm = TRUE),
mean_baseline = mean(baseline, na.rm = TRUE))

model1 <- lm(outcome ~ treat_indicator, data = merged_data)
summary(model1)

model2 <- lm(outcome ~ treat_indicator + baseline, data = merged_data)
summary(model2)

model_multi <- lm(outcome ~ factor(treatment) + baseline,
data = merged_data)
summary(model_multi)

library(stargazer)
stargazer(
  model1,        # simple ITT
  model2,        # ITT + baseline
  model_multi,   # multi-arm
  type = "text",
  title = "Treatment Effects on Endline Test Scores",
  dep.var.labels = "Endline IRT Score",
  covariate.labels = c(
    "Any Treatment",
    "Baseline Score",
    "Standard Treatment",
    "Flexible Treatment" ),
  omit.stat = c("f", "ser"),
  digits = 3)


library(broom)
library(ggplot2)
library(dplyr)
coefs <- tidy(model_multi) |>
  filter(grepl("factor\\(treatment\\)", term)) |>
  mutate(
    arm = case_when(
      term == "factor(treatment)1" ~ "Standard",
      term == "factor(treatment)2" ~ "Flexible" ) )
ggplot(coefs, aes(x = arm, y = estimate)) +
  geom_point(size = 3) +
  geom_errorbar(aes(
    ymin = estimate - 1.96 * std.error,
    ymax = estimate + 1.96 * std.error ), width = 0.1) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  labs(
    x = "Treatment Arm",
    y = "Effect on Endline Score (SD units)",
    title = "Estimated Treatment Effects vs Control" ) +
  theme_minimal()

p <- ggplot(coefs, aes(x = arm, y = estimate)) +
geom_point(size = 3) +
geom_errorbar(aes( ymin = estimate - 1.96 * std.error,ymax = estimate + 1.96 * std.error ), width = 0.1) +
geom_hline(yintercept = 0, linetype = "dashed") +
labs( x = "Treatment Arm", y = "Effect on Endline Score (SD units)",
title = "Estimated Treatment Effects vs Control" ) + theme_minimal()
ggsave("figures/treatment_effect_plot.png", p, width = 7, height = 5, dpi = 300)