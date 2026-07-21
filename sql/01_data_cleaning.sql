--00_CREATE_TABLE

--Copying data from the original table to a new table
CREATE TABLE layoffs_staging
(LIKE layoffs INCLUDING ALL);

--Now we need to insert the data into the new table
SELECT * FROM layoffs_staging;

INSERT INTO layoffs_staging
SELECT * FROM layoffs;


--or another option?
CREATE TABLE layoffs (
    company TEXT,
    location TEXT,
    industry TEXT,
    total_laid_off INTEGER,
    percentage_laid_off NUMERIC,
    date TEXT,
    stage TEXT,
    country TEXT,
    funds_raised_millions NUMERIC
);



--------------------------------------------------------------------------------------------------
--01_REMOVING DUPLICATES

--Preview/check
SELECT *,
ROW_NUMBER () OVER(
PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, date, stage, country, funds_raised_millions)
AS row_num
FROM layoffs_staging;


--Grouping
WITH duplicate_cte AS (
SELECT *,
	ROW_NUMBER() OVER(
		PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, date, stage, country, funds_raised_millions)
	AS row_num
FROM layoffs_staging
)

 
--Display rows that have an identical combination of values
SELECT * FROM duplicate_cte 
WHERE row_num > 1;


--Example with duplicates
SELECT * FROM layoffs_staging
WHERE company = 'Casper';


---------------------------
--Deleting duplicates—but it's not working. Need to create a new table?
WITH duplicate_cte AS (
SELECT ctid,
	ROW_NUMBER() OVER(
		PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, date, stage, country, funds_raised_millions)
	AS row_num
FROM layoffs_staging
)
 

DELETE FROM layoffs_staging
USING duplicate_cte 
WHERE layoffs_staging.ctid = duplicate_cte.ctid
AND duplicate_cte.row_num> 1;


------------------------------------

DROP TABLE IF EXISTS layoffs_staging2;

CREATE TABLE layoffs_staging2 AS
SELECT *,
       ROW_NUMBER() OVER(
           PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, date, stage, country, funds_raised_millions
       ) AS row_num
FROM layoffs_staging;


--NEW
SELECT 
    company,
    location,
    industry,
    total_laid_off,
    date,
    COUNT(*) AS cnt
FROM layoffs_staging
GROUP BY 
    company,
    location,
    industry,
    total_laid_off,
    date
HAVING COUNT(*) > 1
ORDER BY cnt DESC;


SELECT *
FROM (
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY 
                   company, location, industry, total_laid_off, date
               ORDER BY company
           ) AS row_num
    FROM layoffs_staging
) t
WHERE row_num > 1;


--Deletion
WITH cte AS (
    SELECT ctid,
           ROW_NUMBER() OVER(
               PARTITION BY company, location, industry, total_laid_off, date
               ORDER BY company
           ) AS row_num
    FROM layoffs_staging
)
DELETE FROM layoffs_staging t
USING cte
WHERE t.ctid = cte.ctid
AND cte.row_num > 1;


--Return 0 rows
SELECT *
FROM (
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY company, location, industry, total_laid_off, date
           ) AS row_num
    FROM layoffs_staging
) t
WHERE row_num > 1;


--Final table
SELECT *
FROM layoffs_staging;





-------------------------------------------------------------------------------------------------
--02_STANDARDIZING DATA - finding issues and fixing it

SELECT company, TRIM(company) FROM layoffs_staging2;

UPDATE layoffs_staging2
SET company = TRIM(company);

SELECT * FROM layoffs_staging2;


--SELECT DISTINCT(industry) FROM layoffs_staging2
--ORDER BY 1;


SELECT * FROM layoffs_staging2
WHERE industry LIKE 'Crypto%';

UPDATE layoffs_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';


--Checking that there are no more variants
SELECT DISTINCT industry
FROM layoffs_staging2
ORDER BY industry;


--Checking that the table now contains only 'Crypto'
SELECT *
FROM layoffs_staging2
ORDER BY industry;


SELECT DISTINCT industry
FROM layoffs_staging2;


--found United States. - with a period
SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY 1;



SELECT * FROM layoffs_staging2
WHERE country LIKE 'United States%';


SELECT DISTINCT country, TRIM(TRAILING '.' FROM country)
FROM layoffs_staging2
ORDER BY 1;


UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';


--check
SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY country;



SELECT date,
TO_DATE(date, 'MM/DD/YYYY')
FROM layoffs_staging2;


UPDATE layoffs_staging2
SET date = TO_DATE(date, 'MM/DD/YYYY')


SELECT * FROM layoffs_staging2;



ALTER TABLE layoffs_staging2
ALTER COLUMN date TYPE DATE
USING TO_DATE(date, 'YYYY/MM/DD');

SELECT * FROM layoffs_staging2;


----------------------------------------------------------------------------------------------
--03_REMOVING NULL VALUES OR BLACK VALUES

SELECT * FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

--There are few blank
SELECT * FROM layoffs_staging2
WHERE industry IS NULL
OR industry = '';


SELECT * FROM layoffs_staging2
WHERE company = 'Airbnb';


--JOIN:
--SELECT * FROM layoffs_staging2 t1
--JOIN layoffs_staging2 t2
--	ON t1.company = t2.company
--	AND t1.location = t2.location
--WHERE (t1.industry IS NULL OR t1.industry = '')
--AND t2.industry IS NOT NULL;



SELECT t1.industry, t2.industry
FROM layoffs_staging t1
JOIN layoffs_staging2 t2
	ON t1.company = t2.company
WHERE (t1.industry IS NULL OR t1.industry = '')
AND t2.industry IS NOT NULL;


UPDATE layoffs_staging2 AS t1
SET industry = t2.industry
FROM layoffs_staging2 AS t2
WHERE t1.company = t2.company
  AND (t1.industry IS NULL OR t1.industry = '')
  AND t2.industry IS NOT NULL;
--nefungovalo to

--Corrections-set the empty fields to NULL
UPDATE layoffs_staging2
SET industry = NULL
WHERE industry = '';

--update
UPDATE layoffs_staging2 AS t1
SET industry = t2.industry
FROM layoffs_staging2 AS t2
WHERE t1.company = t2.company
  AND t1.industry IS NULL
  AND t2.industry IS NOT NULL;


--check
SELECT * FROM layoffs_staging2
WHERE company = 'Airbnb';


SELECT * FROM layoffs_staging2
WHERE company LIKE 'Bally%';


SELECT * FROM layoffs_staging2;


---------------------------------------------------------------------------------
--04_REMOVING COLUMNS

SELECT * FROM  layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

DELETE
FROM  layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

--check
SELECT * FROM layoffs_staging2;


--Deleting column row_num
ALTER TABLE layoffs_staging2
DROP COLUMN row_num;

--Final data
SELECT * FROM layoffs_staging2;

