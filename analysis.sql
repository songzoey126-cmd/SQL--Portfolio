-- ========================================
-- Case Study #4: Data Bank
-- SQL Dialect: PostgreSQL
-- Section A: Customer Nodes Exploration
-- ========================================

-- A1. Count unique node IDs across the system

SELECT COUNT(DISTINCT node_id) AS unique_nodes
FROM data_bank.customer_nodes;


-- A2. Count unique node IDs per region

SELECT region_id,
       COUNT(DISTINCT node_id) AS node_count
FROM data_bank.customer_nodes
GROUP BY region_id;


-- A3. Count unique customers per region

SELECT region_id,
       COUNT(DISTINCT customer_id) AS customer_count
FROM data_bank.customer_nodes
GROUP BY region_id;


-- A4. Calculate the average duration of completed allocations
-- Exclude open-ended records (pending validation)

SELECT AVG(end_date - start_date) AS avg_days
FROM data_bank.customer_nodes
WHERE end_date < DATE '9999-12-31';


-- A5. Calculate allocation duration percentiles by region

SELECT region_id,
       PERCENTILE_CONT(0.5)
       WITHIN GROUP (ORDER BY end_date - start_date) AS median_days,
       PERCENTILE_CONT(0.8)
       WITHIN GROUP (ORDER BY end_date - start_date) AS p80_days,
       PERCENTILE_CONT(0.95)
       WITHIN GROUP (ORDER BY end_date - start_date) AS p95_days
FROM data_bank.customer_nodes
WHERE end_date < DATE '9999-12-31'
GROUP BY region_id;
