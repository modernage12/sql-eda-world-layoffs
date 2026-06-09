-- EDA - Exploratory Data Analysis

-- Fase di esplorazione iniziale

SELECT *
FROM layoffs_staging2;

-- Controllo il numero massimo di licenziati che ci sia stato una singola volta, e la percentuale massima
SELECT MAX(total_laid_off), MAX(percentage_laid_off)
FROM layoffs_staging2;

-- Controllo quali aziende hanno licenziato tutti i dipendenti
SELECT *
FROM layoffs_staging2
WHERE percentage_laid_off = 1; # 1 equivale a licenziamento del 100% dei dipendenti

SELECT *
FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY total_laid_off DESC; # Ordino per licenziamenti totali

-- Controllo quali aziende hanno licenziato di più nel totale
SELECT company, SUM(total_laid_off) total
FROM layoffs_staging2
GROUP BY company # Avendo aggregatore SUM, raggruppo per azienda la somma dei licenziati
ORDER BY total DESC;

-- Controllo quali settori hanno licenziato di più
SELECT industry, SUM(total_laid_off) total
FROM layoffs_staging2
GROUP BY industry
ORDER BY total DESC
LIMIT 3; # Prendo i top 3

-- Controllo in quali paesi ci sono stati più licenziamenti
SELECT country, SUM(total_laid_off) total
FROM layoffs_staging2
GROUP BY country
ORDER BY total DESC;

-- Controllo inizio raccolta dati e data più recente
SELECT MIN(`date`), MAX(`date`)
FROM layoffs_staging2;

-- Controllo quanti licenziamenti abbiamo avuto per anno
SELECT YEAR(`date`) `year`, SUM(total_laid_off) total # Funzione YEAR() estrae l'anno da cella formato DATE 
FROM layoffs_staging2
GROUP BY `year`
ORDER BY `year` DESC; # Dall'anno più recente a quello meno recente

-- Controllo quali stage dell'azienda hanno più licenziamenti
SELECT stage, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY 1 # 1 indica la prima colonna; raggruppo per stage
ORDER BY 2 DESC; # 2 la seconda colonna, posso usarla al posto di aliases; ordino da maggiori licenziamenti ai minori

-- Rolling Total e analisi avanzate

-- Prova estrazione dati anno-mese e somma dei licenziamenti per ognuno di essi
SELECT SUBSTRING(`date`, 1, 7) year_and_month, SUM(total_laid_off)
FROM layoffs_staging2
WHERE SUBSTRING(`date`, 1, 7) IS NOT NULL # in WHERE non vanno gli alias
GROUP BY year_and_month
ORDER BY year_and_month ASC;

-- Creo CTE, inserisco gli alias all'inizio
WITH rolling_total (year_and_month, total_off) AS
(
	SELECT SUBSTRING(`date`, 1, 7), SUM(total_laid_off)
	FROM layoffs_staging2
	WHERE SUBSTRING(`date`, 1, 7) IS NOT NULL
	GROUP BY 1
	ORDER BY 1 ASC
)
SELECT *, SUM(total_off) OVER(ORDER BY year_and_month) rolling # Window function per rolling total senza PARTITION BY e ordinato su data
FROM rolling_total;

-- Prova con company
SELECT company, SUBSTRING(`date`, 1, 7) year_and_month, SUM(total_laid_off)
FROM layoffs_staging2
WHERE SUBSTRING(`date`, 1, 7) IS NOT NULL # in WHERE non vanno gli alias
GROUP BY company, year_and_month
ORDER BY year_and_month ASC;

-- Creo CTE per interpolare quei dati, praticamente uguale alla precedente
-- Così riesco a vedere quale azienda, quando e quanti licenziamenti ha fatto e il loro accumulo negli anni
WITH rolling_total_company (company, year_and_month, total_off) AS
(
	SELECT company, SUBSTRING(`date`, 1, 7) year_and_month, SUM(total_laid_off)
	FROM layoffs_staging2
	WHERE SUBSTRING(`date`, 1, 7) IS NOT NULL
	GROUP BY company, year_and_month # Raggruppo per company e anni-mese sta volta
	ORDER BY year_and_month ASC
)
SELECT *, SUM(total_off) OVER(ORDER BY year_and_month, company) rolling # Rolling sum ordinando prima per anno e poi azienda
FROM rolling_total_company;

-- Doppia CTE per filtrare e ottenere dati riguardo alle aziende che hanno licenziato di più, quando e quanto
-- seconda CTE che usa la prima per rankare le aziende in base al numero di licenziati per anno
WITH rolling_total_company (company, `year`, total_off) AS
(
	SELECT company, YEAR(`date`), SUM(total_laid_off) # Uso solo l'anno sta volta
	FROM layoffs_staging2
	WHERE YEAR(`date`) IS NOT NULL
	GROUP BY company, 2 # Raggruppo per company e anni sta volta
	ORDER BY 2 ASC
), ranked AS 
(
	SELECT *, DENSE_RANK() OVER(PARTITION BY `year` ORDER BY total_off DESC) `rank`
    # Con DENSE_RANK() creo una CTE in cui per ogni riga partizionata in abse all'anno, quindi per ogni anno, e ordinata in base a ordine discendente
    # di total laid off, quindi il numero più grande di laid off è primo, dà una "classifica"
	FROM rolling_total_company # Uso la CTE precedente
)
SELECT *
FROM ranked
WHERE `rank` <= 5; -- Filtro per le top 5 in base ai licenziamenti
