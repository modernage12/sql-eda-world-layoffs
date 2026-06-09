# World Layoffs: SQL Exploratory Data Analysis (EDA)

Questo progetto accosta la fase di **Exploratory Data Analysis (EDA)** al dataset precedentemente pulito sui licenziamenti globali (2020-2023). L'obiettivo è interrogare il database per identificare trend, pattern e insight chiave, scoprendo quali aziende, settori e periodi storici sono stati maggiormente impattati.

---

## Obiettivi dell'Analisi

L'esplorazione dei dati è stata strutturata senza un'agenda rigida, muovendosi da query di base fino a logiche avanzate per rispondere a domande cruciali:

* Quali sono stati i picchi massimi di licenziamento in un singolo giorno.
* Quali settori e paesi hanno registrato l'impatto economico più profondo.
* Come sono progrediti i licenziamenti su base mensile (Calcolo cumulativo).
* Quali sono le top 5 aziende per numero di licenziamenti in ciascun anno.

---

## Pipeline di Analisi (Query Principali)

### 1. Esplorazione Iniziale e Outlier

Verifica dei picchi massimi registrati nel dataset e identificazione delle aziende che hanno cessato totalmente le attività (100% di licenziamenti, indicati con `percentage_laid_off = 1`).

```sql
SELECT MAX(total_laid_off), MAX(percentage_laid_off)
FROM layoffs_staging2;

SELECT company, total_laid_off, funds_raised_millions
FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY total_laid_off DESC;

```

### 2. Aggregazioni per Categoria

Analisi del totale dei licenziamenti raggruppati per metriche macroeconomiche. I dati evidenziano come le aziende **Post-IPO** e i settori **Consumer** e **Retail** abbiano subito le perdite maggiori.

```sql
-- Licenziamenti totali per azienda
SELECT company, SUM(total_laid_off) AS total
FROM layoffs_staging2
GROUP BY company
ORDER BY total DESC;

-- Licenziamenti totali per settore
SELECT industry, SUM(total_laid_off) AS total
FROM layoffs_staging2
GROUP BY industry
ORDER BY total DESC;

-- Licenziamenti totali per paese
SELECT country, SUM(total_laid_off) AS total
FROM layoffs_staging2
GROUP BY country
ORDER BY total DESC;

```

### 3. Analisi Temporale e Rolling Total (Totale Cumulativo)

Per tracciare l'andamento storico dal marzo 2020 a marzo 2023, è stata utilizzata una funzione `SUBSTRING` all'interno di una **CTE** per calcolare l'andamento progressivo mese per mese.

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

### 4. Classifica delle Top 5 Aziende per Anno

Attraverso l'uso di una doppia CTE e della Window Function `DENSE_RANK()`, è stata creata una classifica indipendente per ogni singolo anno per isolare le 5 aziende con il maggior numero di licenziamenti.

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

## Funzioni SQL Utilizzate

| Funzione / Clausola | Tipologia | Scopo Applicato |
| --- | --- | --- |
| `SUM()`, `MAX()`, `MIN()` | Aggregazione | Calcolo di totali, massimi storici e range temporali |
| `YEAR()` | Data | Estrazione dell'anno dalle date per trend annuali |
| `SUBSTRING()` | Stringa | Isolamento di anno e mese (YYYY-MM) per l'analisi temporale |
| `SUM() OVER(ORDER BY)` | Window Function | Calcolo del Rolling Total cumulativo nel corso dei tre anni |
| `DENSE_RANK() OVER(PARTITION BY)` | Window Function | Creazione di classifiche annuali per azienda senza salti di posizione |

---

## TL;DR

Il progetto applica tecniche di Exploratory Data Analysis (EDA) in SQL per estrarre insight da un dataset storico di licenziamenti. Sfruttando funzioni aggregate, CTE multiple e Window Functions (`DENSE_RANK` e `SUM OVER`), l'analisi mappa l'andamento macroeconomico tra il 2020 e il 2023, evidenziando i picchi temporali, i paesi più colpiti (USA in primis) e i top licenziatari del settore tech su base annuale.
