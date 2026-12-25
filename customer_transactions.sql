-- Case Study #4: Data Bank | B. Customer Transactions
-- Source: https://8weeksqlchallenge.com/case-study-4/
-- PostgreSQL 13. Run after loading the Data Bank schema and sample data.

-- B1. Transaction count and total amount by transaction type.
SELECT txn_type,
       COUNT(*) AS transaction_count,
       SUM(txn_amount) AS total_amount
FROM data_bank.customer_transactions
GROUP BY txn_type
ORDER BY txn_type;

-- B2. Average number of deposits and total amount deposited per depositor.
-- Each customer with at least one deposit has equal weight.
SELECT AVG(deposit_count) AS avg_deposit_count,
       AVG(total_deposit) AS avg_total_deposit
FROM (
    SELECT customer_id,
           COUNT(*) AS deposit_count,
           SUM(txn_amount) AS total_deposit
    FROM data_bank.customer_transactions
    WHERE txn_type = 'deposit'
    GROUP BY customer_id
) AS customer_deposits;

-- B3. Monthly customer count for customers with more than one deposit
-- and at least one purchase or withdrawal during the same month.
SELECT txn_month,
       COUNT(*) AS customer_count
FROM (
    SELECT customer_id,
           DATE_TRUNC('month', txn_date) AS txn_month,
           SUM(CASE WHEN txn_type = 'deposit' THEN 1 ELSE 0 END) AS deposit_count,
           SUM(CASE WHEN txn_type = 'purchase' THEN 1 ELSE 0 END) AS purchase_count,
           SUM(CASE WHEN txn_type = 'withdrawal' THEN 1 ELSE 0 END) AS withdrawal_count
    FROM data_bank.customer_transactions
    GROUP BY customer_id, txn_month
) AS monthly_transactions
WHERE deposit_count > 1
  AND (purchase_count >= 1 OR withdrawal_count >= 1)
GROUP BY txn_month
ORDER BY txn_month;

-- B4. Closing balance for each customer in each month with transactions.
-- Assume a zero opening balance. Months without activity are omitted.
SELECT customer_id,
       txn_month,
       monthly_change,
       SUM(monthly_change) OVER (
           PARTITION BY customer_id
           ORDER BY txn_month
       ) AS closing_balance
FROM (
    SELECT customer_id,
           DATE_TRUNC('month', txn_date) AS txn_month,
           SUM(CASE WHEN txn_type = 'deposit' THEN txn_amount
                    ELSE -txn_amount END) AS monthly_change
    FROM data_bank.customer_transactions
    GROUP BY customer_id, txn_month
) AS monthly_transactions
ORDER BY customer_id, txn_month;

-- B5. What percentage of customers increased their balance by more than 5%?
-- Compare the first and last active months' closing balances.
-- Include only customers whose first closing balance was positive.
WITH monthly_transactions AS (
    SELECT customer_id,
           DATE_TRUNC('month', txn_date) AS txn_month,
           SUM(CASE WHEN txn_type = 'deposit' THEN txn_amount
                    ELSE -txn_amount END) AS monthly_change
    FROM data_bank.customer_transactions
    GROUP BY customer_id, txn_month
),
monthly_balances AS (
    SELECT customer_id,
           txn_month,
           SUM(monthly_change) OVER (
               PARTITION BY customer_id
               ORDER BY txn_month
           ) AS closing_balance
    FROM monthly_transactions
),
customer_balances AS (
    SELECT DISTINCT customer_id,
           FIRST_VALUE(closing_balance) OVER (
               PARTITION BY customer_id
               ORDER BY txn_month
           ) AS first_balance,
           LAST_VALUE(closing_balance) OVER (
               PARTITION BY customer_id
               ORDER BY txn_month
               ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
           ) AS last_balance
    FROM monthly_balances
),
growth AS (
    SELECT customer_id,
           (last_balance - first_balance) * 100.0 / first_balance AS growth_rate
    FROM customer_balances
    WHERE first_balance > 0
)
SELECT ROUND(
           AVG(CASE WHEN growth_rate > 5 THEN 1 ELSE 0 END) * 100, 2
       ) AS customer_percentage
FROM growth;
