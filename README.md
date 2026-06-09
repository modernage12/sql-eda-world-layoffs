# World Layoffs: SQL Exploratory Data Analysis (EDA)

This project applies Exploratory Data Analysis (EDA) to the previously cleaned dataset on global layoffs (2020-2023). The goal is to query the database to identify trends, patterns, and key insights, discovering which companies, industries, and historical periods were impacted the most.

---

## Analysis Objectives

The data exploration was structured without a rigid agenda, moving from basic queries to advanced logic to answer crucial questions:

* What the maximum layoff peaks were on a single day.
* Which industries and countries recorded the deepest economic impact.
* How layoffs progressed on a monthly basis (cumulative calculation).
* Which are the top 5 companies by number of layoffs for each year.

---

## Analysis Pipeline (Main Queries)

### 1. Initial Exploration and Outliers

Verifying the maximum peaks recorded in the dataset and identifying companies that completely ceased operations (100% layoffs, indicated by `percentage_laid_off = 1`).

```sql
SELECT MAX(total_laid_off), MAX(percentage_laid_off)
FROM layoffs_staging2;

SELECT company, total_laid_off, funds_raised_millions
FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY total_laid_off DESC;

```

### 2. Aggregations by Category

Analysis of total layoffs grouped by macroeconomic metrics. The data highlights how Post-IPO companies and the Consumer and Retail industries suffered the heaviest losses.

```sql
-- Total layoffs per company
SELECT company, SUM(total_laid_off) AS total
FROM layoffs_staging2
GROUP BY company
ORDER BY total DESC;

-- Total layoffs per industry
SELECT industry, SUM(total_laid_off) AS total
FROM layoffs_staging2
GROUP BY industry
ORDER BY total DESC;

-- Total layoffs per country
SELECT country, SUM(total_laid_off) AS total
FROM layoffs_staging2
GROUP BY country
ORDER BY total DESC;

```

### 3. Temporal Analysis and Rolling Total (Cumulative Total)

To track the historical trend from March 2020 to March 2023, a `SUBSTRING` function was used inside a **CTE** to calculate the monthly progression.

```sql
WITH rolling_total (year_and_month, total_off) AS (
    SELECT SUBSTRING(`date`, 1, 7), SUM(total_laid_off)
    FROM layoffs_staging2
    WHERE SUBSTRING(`date`, 1, 7) IS NOT NULL
    GROUP BY 1
    ORDER BY 1 ASC
)
SELECT year_and_month, total_off, 
       SUM(total_off) OVER(ORDER BY year_and_month) AS rolling_total_growth
FROM rolling_total;

```

### 4. Ranking of Top 5 Companies per Year

Through the use of a double CTE and the `DENSE_RANK()` Window Function, an independent ranking was created for each individual year to isolate the top 5 companies with the highest number of layoffs.

```sql
WITH rolling_total_company (company, `year`, total_off) AS (
    SELECT company, YEAR(`date`), SUM(total_laid_off)
    FROM layoffs_staging2
    WHERE YEAR(`date`) IS NOT NULL
    GROUP BY company, YEAR(`date`)
),
ranked AS (
    SELECT *,
        DENSE_RANK() OVER(PARTITION BY `year` ORDER BY total_off DESC) AS ranking
    FROM rolling_total_company
)
SELECT *
FROM ranked
WHERE ranking <= 5;

```

---

## SQL Functions Used

| Function / Clause | Type | Applied Purpose |
| --- | --- | --- |
| `SUM()`, `MAX()`, `MIN()` | Aggregation | Calculation of totals, historical maximums, and time ranges |
| `YEAR()` | Date | Extracting the year from dates for annual trends |
| `SUBSTRING()` | String | Isolating year and month (YYYY-MM) for temporal analysis |
| `SUM() OVER(ORDER BY)` | Window Function | Calculation of the cumulative Rolling Total over the three years |
| `DENSE_RANK() OVER(PARTITION BY)` | Window Function | Creating annual rankings per company without skipping positions |

---

## TL;DR

The project applies Exploratory Data Analysis (EDA) techniques in SQL to extract insights from a historical layoffs dataset. Leveraging aggregate functions, multiple CTEs, and Window Functions (`DENSE_RANK` and `SUM OVER`), the analysis maps the macroeconomic trends between 2020 and 2023, highlighting temporal peaks, the most affected countries (primarily the USA), and the top tech sector layoffs on an annual basis.
