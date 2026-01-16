SELECT
  user_id,
  ROUND(AVG(amount), 2) AS AOV
FROM payments
GROUP BY user_id
ORDER BY user_id;

SELECT
  user_id,
  SUM(amount) AS LTV
FROM payments
GROUP BY user_id
ORDER BY LTV DESC;

SELECT
  user_id,
  SUM(amount) AS LTV
FROM payments
GROUP BY user_id
ORDER BY LTV DESC
LIMIT 5;

SELECT
  ROUND(SUM(amount) / COUNT(DISTINCT user_id), 2) AS avg_LTV
FROM payments;
