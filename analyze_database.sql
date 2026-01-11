DROP VIEW IF EXISTS vw_interest; 
DROP VIEW IF EXISTS vw_inactive_accounts;
DROP VIEW IF EXISTS vw_recurring_transactions;
DROP FUNCTION IF EXISTS fn_calculate_interest(INTEGER); 


-- 1. Average credit limit of each type of credit card
/*
This querry allows the bank to know what type of credit card grants the highest credit limit on average, so people can apply
to different credit cards according to personal needs. In real world situation, this table will have more observations
as the there are some other types of credit cards out there with various functions and issuers.
*/
SELECT
    tp.card_type,
    ROUND(AVG(c.credit_limit), 2) AS avg_credit_limit
FROM card c
JOIN card_type tp
    ON c.card_type_id = tp.card_type_id
GROUP BY 
    tp.card_type
ORDER BY
    avg_credit_limit DESC;

-- 2. View to identify inactive accounts
-- According to definition, an account becomes inactive after 12 months with no customer-initiated transactions

CREATE OR REPLACE VIEW vw_inactive_accounts AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.contact_number,
    a.account_id,
    AGE(a.last_transaction_date, a.date_opened) AS days_active,
    AGE(CURRENT_DATE, a.last_transaction_date) AS days_inactive
FROM customer c
JOIN customer_to_account cta
    ON c.customer_id = cta.customer_id
JOIN account a
    ON a.account_id = cta.account_id
WHERE 
    AGE(CURRENT_DATE, a.last_transaction_date) > '1 year'
ORDER BY 
    days_inactive DESC;

-- 3. Identify potential VIP customers: customers who have big loan (>45000) and high credit-limit (>8000)
 /* 
Loans and credit limits largely reflect an individual's consumption habit and financial standing. The credit limit of the credit card will 
usually adjust monthly according to the customer's previous month's overall spending--the more the spending, the higher the credit limit. 
This table serves as a CRM tool to identify potential VIP customers and target more suitable financial products advertisements of the bank.
 */

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.contact_number
FROM customer c
JOIN customer_to_loan ctl
    ON c.customer_id = ctl.customer_id
JOIN loan l
    ON ctl.loan_id = l.loan_id 
JOIN loan_status ls
    ON l.loan_status_id = ls.loan_status_id
    AND ls.loan_status <> 'Rejected'
GROUP BY
    c.customer_id, c.first_name, c.last_name, c.email, c.contact_number
HAVING
    SUM(l.loan_amount) > 45000

INTERSECT

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.contact_number
FROM customer c
JOIN customer_to_card ctc
    ON c.customer_id = ctc.customer_id
JOIN card cr
    ON ctc.card_id = cr.card_id
GROUP BY
    c.customer_id, c.first_name, c.last_name, c.email, c.contact_number
HAVING
    SUM(cr.credit_limit) > 8000;

-- 4. Credit card cross-sell opportunities for target customers using JOIN, CTE and EXCEPT
/* 
This query identifies customers with great transaction amounts (>4000) but no credit card. 
Credit cards are very powerful in the sense of convenience, borrowing power, security, rewards, and fraud protection. 
The user research department may use this information to understand the reasons, offer related consultation services and send targeted ads.
*/

SELECT DISTINCT
    c.first_name,
    c.last_name,
    c.email,
    c.contact_number
FROM customer c
JOIN customer_to_account cta
    ON c.customer_id = cta.customer_id
JOIN account a
    ON a.account_id = cta.account_id
JOIN transaction t
    ON t.account_id = a.account_id
WHERE t.transaction_amount > 4000 
    AND c.customer_id IN
    (SELECT customer_id FROM customer
    EXCEPT
    SELECT customer_id FROM customer_to_card);

-- 5. View for recurring non-deposit transactions/subscriptions

CREATE OR REPLACE VIEW vw_recurring_transactions AS
    WITH repetitive_tr AS(
         SELECT 
            t.transaction_id,
            t.account_id,
            t.transaction_date,
            t.transaction_amount,
            t.account_balance_after,
            tp.transaction_type,
            LAG(t.transaction_date) OVER(
                PARTITION BY t.account_id, t.transaction_amount, tp.transaction_type
                ORDER BY t.transaction_date
            ) AS prev_date
        FROM transaction t
            INNER JOIN transaction_type tp
            ON t.transaction_type_id = tp.transaction_type_id
        WHERE tp.transaction_type <> 'Deposit'
    ),

    time_diff AS (
        SELECT *,
        (transaction_date - prev_date) AS diff_days
        FROM repetitive_tr
        WHERE prev_date IS NOT NULL
    )
    SELECT 
        transaction_id,
        account_id,
        transaction_amount,
        transaction_date,
        transaction_type,
        account_balance_after,
        diff_days
    FROM time_diff
    WHERE diff_days IN (7, 14, 21)
        OR diff_days BETWEEN 28 AND 31;

-- 6. Find the average loan amount for each age group using CASE WHEN and CTE
/* 
This query allows comparison of borrowing behavior across age demographics. This information is 
useful for risk profiling, marketing segmentation and lending strategy analysis.
*/

WITH age_cte AS (
    SELECT *,
        CASE
            WHEN age < 18
                THEN 'Below 18'
            WHEN age BETWEEN 18 AND 29 
                THEN '18-29'
            WHEN age BETWEEN 30 AND 39
                THEN '30-39'
            WHEN age BETWEEN 40 AND 49
                THEN '40-49'
            WHEN age BETWEEN 50 AND 64
                THEN '50-64'
            WHEN age >= 65
                THEN '65+'
            ELSE 'Unknown'
        END AS age_group
    FROM customer
)

SELECT 
    a.age_group,
    ROUND(AVG(l.loan_amount), 2) AS avg_loan
FROM age_cte a
JOIN customer_to_loan ctl 
    ON a.customer_id = ctl.customer_id
JOIN loan l
    ON l.loan_id = ctl.loan_id
JOIN loan_status ls
    ON ls.loan_status_id = l.loan_status_id
GROUP BY 
    a.age_group
ORDER BY 
    avg_loan DESC;

-- 7. City-level running total of transaction amounts over time using a window function
/* 
Having this information will help the bank to see growth in transaction volume over time of each city. 
Based on this finding, they can identify suitable markets to open more branches and attract more customers. 
*/

SELECT 
    c.city,
    t.transaction_date,
    t.transaction_amount,
    SUM(t.transaction_amount) OVER (
        PARTITION BY c.city
        ORDER BY t.transaction_date
    ) AS running_total
FROM transaction t
    JOIN account a 
        ON a.account_id = t.account_id
    JOIN customer_to_account ca 
        ON ca.account_id = a.account_id
    JOIN customer c 
        ON c.customer_id = ca.customer_id
ORDER BY 
    c.city, 
    t.transaction_date;

-- 8. Identify branches that have significant transaction activity in a year using GROUP BY and HAVING
/*
This query compares branch performance and rank high-traffic branches (branches with more than 50 transactions) by activity level.
This information ultimately supports future operational or resource allocation decisions of the bank.
*/

SELECT 
    branch_id,
    COUNT(transaction_id) AS transaction_count,
    SUM(transaction_amount) AS transaction_value
FROM 
    transaction
GROUP BY 
    branch_id
HAVING 
    COUNT(transaction_id) > 50
ORDER BY 
    transaction_count DESC, transaction_value DESC;

-- 9. Function to calculate monthly interest
CREATE OR REPLACE FUNCTION fn_calculate_interest(ln_id INTEGER)
RETURNS NUMERIC
AS $$
BEGIN
    RETURN 
    (SELECT ROUND(loan_amount * interest_rate / 100, 2)
    FROM loan
    WHERE ln_id = loan.loan_id);
END;
$$
LANGUAGE plpgsql;

-- 10. View to show the loan and interest of each customer
CREATE OR REPLACE VIEW vw_interest AS
SELECT 
    c.customer_id,
    c.first_name,
    c.last_name,
    l.loan_amount,
    fn_calculate_interest(l.loan_id) AS interest_amount,
    l.loan_term
FROM customer c
    JOIN customer_to_loan ctl
        ON c.customer_id = ctl.customer_id
    JOIN loan l
        ON l.loan_id = ctl.loan_id
    JOIN loan_type lt
        ON lt.loan_type_id = l.loan_type_id
    JOIN loan_status ls
        ON ls.loan_status_id = l.loan_status_id
WHERE ls.loan_status = 'Approved';

-- 11. Find customers considered "High-risk"
/* High-risk customers are those who spend more than credit limit and was rejected a loan application. This information 
enables earlier and more targeted actions towards customers with multiple warning signs of financial instability
to prevent defaults or losses.
*/

SELECT 
    c.customer_id,
    c.first_name,
    c.last_name,
    cr.card_id,
    (cr.credit_card_balance / cr.credit_limit) AS utilization_ratio
FROM customer c
JOIN customer_to_card ctc
    ON c.customer_id = ctc.customer_id
JOIN card cr
    ON cr.card_id = ctc.card_id
WHERE c.customer_id IN (
    SELECT ctl.customer_id
    FROM customer_to_loan ctl
    WHERE ctl.loan_id IN (
        SELECT l.loan_id
        FROM loan l
        JOIN loan_status ls
            ON ls.loan_status_id = l.loan_status_id
        WHERE ls.loan_status = 'Rejected'
    )
)
AND (cr.credit_card_balance / cr.credit_limit) > 1
ORDER BY 
    utilization_ratio DESC;