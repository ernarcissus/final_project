SELECT
    t.ID_client AS 'ID клиента',
    COUNT(*) AS 'Количество операций за период',
    ROUND(AVG(t.Sum_payment), 2) AS 'Средний чек за годовой период',
    ROUND(SUM(t.Sum_payment) / 12, 2) AS 'Средняя сумма покупок за месяц'
FROM transactions t
WHERE t.date_new >= '2015-06-01'
  AND t.date_new <  '2016-06-01'
  AND t.ID_client IN (
        SELECT
            ID_client
        FROM transactions
        WHERE date_new >= '2015-06-01'
          AND date_new <  '2016-06-01'
        GROUP BY ID_client
        HAVING COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) = 12
    )
GROUP BY t.ID_client
ORDER BY `Количество операций за период` DESC;

#############

WITH month_totals AS (
  SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    COUNT(*) AS ops_in_month,
    COUNT(DISTINCT ID_client) AS unique_clients,
    ROUND(AVG(Sum_payment), 2) AS avg_check,
    ROUND(SUM(Sum_payment), 2) AS total_sum_month
  FROM transactions
  WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
  GROUP BY DATE_FORMAT(date_new, '%Y-%m')
),
year_totals AS (
  SELECT
    COUNT(*) AS total_ops_year,
    ROUND(SUM(Sum_payment), 2) AS total_sum_year
  FROM transactions
  WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
)
SELECT
  m.month AS 'Месяц',
  m.avg_check AS 'Средний чек за месяц',
  m.ops_in_month AS 'Количество операций в месяце',
  m.unique_clients AS 'Количество клиентов в месяце',
  ROUND((SELECT AVG(ops_in_month) FROM month_totals), 2) AS 'Среднее количество операций (в среднем по месяцам)',
  ROUND((SELECT AVG(unique_clients) FROM month_totals), 2) AS 'Среднее количество клиентов (в среднем по месяцам)',
  CASE WHEN yt.total_ops_year = 0 THEN 0 
       ELSE ROUND(100 * m.ops_in_month / yt.total_ops_year, 2) 
  END AS 'Доля операций от общего количества за год, %',
  CASE WHEN yt.total_sum_year = 0 THEN 0 
       ELSE ROUND(100 * m.total_sum_month / yt.total_sum_year, 2) 
  END AS 'Доля суммы операций от общей суммы за год, %'
FROM month_totals m
CROSS JOIN year_totals yt
ORDER BY m.month;

######

WITH gender_norm AS (
  SELECT
    Id_client,
    CASE
      WHEN Gender IS NULL OR TRIM(Gender) = '' THEN 'NA'
      WHEN UPPER(TRIM(Gender)) IN ('M', 'MALE') THEN 'M'
      WHEN UPPER(TRIM(Gender)) IN ('F', 'FEMALE') THEN 'F'
      ELSE 'NA'
    END AS Gender_norm
  FROM customer
),
gender_monthly AS (
  SELECT
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    g.Gender_norm AS gender,
    COUNT(*) AS operations_count,
    ROUND(SUM(t.Sum_payment), 2) AS total_spent
  FROM transactions t
  LEFT JOIN gender_norm g ON g.Id_client = t.ID_client
  WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
  GROUP BY DATE_FORMAT(t.date_new, '%Y-%m'), g.Gender_norm
),
month_totals AS (
  SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    COUNT(*) AS total_ops_month,
    ROUND(SUM(Sum_payment), 2) AS total_sum_month
  FROM transactions
  WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
  GROUP BY DATE_FORMAT(date_new, '%Y-%m')
)
SELECT
  gm.month AS 'Месяц',
  gm.gender AS 'Пол',
  gm.operations_count AS 'Количество операций',
  gm.total_spent AS 'Сумма покупок',
  ROUND(100 * gm.operations_count / mt.total_ops_month, 2) AS 'Доля операций за месяц, %',
  ROUND(100 * gm.total_spent / mt.total_sum_month, 2) AS 'Доля суммы за месяц, %'
FROM gender_monthly gm
JOIN month_totals mt ON gm.month = mt.month
ORDER BY gm.month, gm.gender;

########

WITH
age_groups AS (
  SELECT
    Id_client,
    CASE
      WHEN Age IS NULL THEN 'NA'
      WHEN Age < 10 THEN '0-9'
      WHEN Age BETWEEN 10 AND 19 THEN '10-19'
      WHEN Age BETWEEN 20 AND 29 THEN '20-29'
      WHEN Age BETWEEN 30 AND 39 THEN '30-39'
      WHEN Age BETWEEN 40 AND 49 THEN '40-49'
      WHEN Age BETWEEN 50 AND 59 THEN '50-59'
      WHEN Age BETWEEN 60 AND 69 THEN '60-69'
      WHEN Age BETWEEN 70 AND 79 THEN '70-79'
      WHEN Age BETWEEN 80 AND 89 THEN '80-89'
      ELSE '90+'
    END AS age_group
  FROM customer
),
tx_with_age AS (
  SELECT
    t.ID_client,
    a.age_group,
    t.Sum_payment,
    DATE_FORMAT(t.date_new, '%Y-Q%q') AS quarter
  FROM transactions t
  LEFT JOIN age_groups a ON a.Id_client = t.ID_client
  WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
),
total_by_age AS (
  SELECT
    age_group,
    COUNT(*) AS total_ops,
    ROUND(SUM(Sum_payment), 2) AS total_sum
  FROM tx_with_age
  GROUP BY age_group
),
quarterly_by_age AS (
  SELECT
    age_group,
    quarter,
    COUNT(*) AS ops_quarter,
    ROUND(SUM(Sum_payment), 2) AS sum_quarter
  FROM tx_with_age
  GROUP BY age_group, quarter
),
quarter_totals AS (
  SELECT
    quarter,
    COUNT(*) AS total_ops_q,
    ROUND(SUM(Sum_payment), 2) AS total_sum_q
  FROM tx_with_age
  GROUP BY quarter
)
SELECT
  q.age_group AS 'Возрастная группа',
  q.quarter AS 'Квартал',
  q.ops_quarter AS 'Количество операций за квартал',
  q.sum_quarter AS 'Сумма за квартал',
  ROUND(100 * q.ops_quarter / qt.total_ops_q, 2) AS 'Доля операций за квартал, %',
  ROUND(100 * q.sum_quarter / qt.total_sum_q, 2) AS 'Доля суммы за квартал, %',
  ROUND(AVG(q.ops_quarter) OVER (PARTITION BY q.age_group), 2) AS 'Среднее кол-во операций по группе (квартально)',
  ROUND(AVG(q.sum_quarter) OVER (PARTITION BY q.age_group), 2) AS 'Средняя сумма по группе (квартально)'
FROM quarterly_by_age q
JOIN quarter_totals qt ON q.quarter = qt.quarter
ORDER BY q.age_group, q.quarter;
