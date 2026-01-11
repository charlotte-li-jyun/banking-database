# DAT 153 Final Project

## 4.1 Project team

- Charlotte Li
- Trang Dang

## 4.2 Source data
**Data Source**: Kaggle - Banking Dataset

**Link to the source**: [Comprehensive Banking Dataset](https://www.kaggle.com/datasets/alanjo/comprehensive-banking-database/data?select=Comprehensive_Banking_Database.csv)  
- This dataset contains detailed information about various banking transactions and customer data. It has been compiled to aid in financial analysis, customer behavior studies, and predictive modeling.

- We chose this dataset because we want to work with financial literacy, a very necessary aspect in everyday life. We want to understand how the banking systems record people’s earnings, savings, and related transactions. Besides, we plan to identify patterns in customers’ spending habits, loan applications, and credit building.
- Our dataset meets the requirements for the project. The data contains customer, account, transaction, card, loan, and feedback information for one bank. It is sufficiently big and complex for us to be are able to create 14 tables out of it.

## 4.3 Database design

This database is designed to model how a bank manages its customers and the financial products they use.

![alt text](ERD_banking.png)
Here is our comprehensive ERD. We have 5 main tables based on the columns present in the dataset, being **customer, account, transaction, card, and loan**. Each table represents a single typical real-world entity in a bank system and is assigned a primary key to uniquely identify each record. All attributes within these tables are atomic and indivisible. Each table has no transitive dependencies, and non-key attributes depend only on the primary key. For example, customer demographic attributes depend solely on `customer_id`, and loan attributes such as loan amount, interest rate, and term depend only on `loan_id`. In addition, just to tell from our `card` and `account` tables: The `account` refers to saving/checking account, and our `card` table refers specifically to credit cards.

From these main tables, **sub-tables** are created to normalize the categorical data, with each table having 2 columns: an id column acting as the primary key and a descriptive categorical value column. We identified that categorical labels (e.g., loan status or transaction type) do not depend on individual loan, card, transaction or account records, but instead represent shared classifications. Storing them in the main table would cause repeated values and inefficient indexing. By moving these attributes into separate lookup tables and referencing them with foreign keys, we eliminated transitive dependencies and improved data consistency, better indexing, and improved query performance. `loan_type` and `loan_status`, branching from the loan table, `card_type` branching from the card table, `transaction_type` under the transaction table, and `account_type` under the account table.

We also have a `branch` table with only one column - `branch_id`, indicating in which bank branch did the loan and transaction happen. The dependency identified here is that branch information is independent of the loan or transaction attributes themselves, yet shared across many records. Storing `branch_id` as a foreign key in both the `loan` and `transaction` tables avoids duplication and preserves normalization while allowing for future branch-level expansion.

Our bridge table design is also clear here, **breaking down the many-to-many relationships to achieve 3NF**: First, one customer can have multiple accounts, and one account can be owned by multiple customers. This is a many-to-many relationship, so we create a bridge table `customer_to_account` between `customer` and `account` tables. When thinking about transactions, we determined that transactions should be associated with accounts rather than directly with customers. One customer can have multiple accounts and can use one account to make none (if they just open an account) or multiple transactions, while each transaction must be made by exactly one account. Therefore, there should be a one-to-many relationship between `account` and `transaction` tables, and the `account` is acting like a bridge between `customer` and `transaction` tables. We put a foreign key `account_id` in the `transaction` table to reflect this relationship. Next, in the context of loan application, a customer may apply for zero or multiple loans, and a loan may have multiple co-applicants. This is a many-to-many relationship, so we have a bridge table `customer_to_loan` between `customer` and `loan` tables. Similarly, one customer can have none or multiple credit cards, and one card can be owned by multiple customers. This is a many-to-many relationship, so we have a bridge table `customer_to_card` between `customer` and `card` tables.  This structure ensures that there is no repetition and redundancy in the main 5 tables and all attributes in all the tables we created are dependent on the primary key only.

Overall, our database design achieves 3NF by:
- Ensuring all attributes are atomic
- Eliminating partial and transitive dependencies
- Separating categorical data based on functional dependencies
- Resolving all many-to-many relationships through bridge tables

**Analyses of the database (tables, views, functions)** 

***Tables***

*`customer` table*

This table stores basic information about each bank customer. Every customer has a unique `customer_id` that acts as the primary key. The table also includes the customer’s first and last name, age, gender, address, city, phone number, and email. This table is important because customer information is one of the bank’s most valuable assets and serves as the foundation for linking customers to different bank products like accounts, loans, and credit cards. All attributes are stored as variable-length character fields except for `customer_id` and `age`, which are integers. In a real-world system, customer IDs would usually be longer and more complex instead of a simple integer. Emails should also be unique, but in this dataset some customers share the same email, so we couldn't apply a UNIQUE constraint.

*`account_type` table*

This table lists the different types of bank accounts, such as current or savings. It separates account categories from the main `account` table to avoid repeated text values and keep the database normalized. This makes it easier to add new account types in the future without changing the `account` table structure. The table has an `account_type_id` (integer) as a primary key and an `account_type` column (varchar) that contains the name of each account type.

*`account` table*

This table stores information about each bank account, including account type, account balance, opening date, and last transaction date. Each account is uniquely identified by an `account_id`, which is the primary key of the table. Same with the customer table, `account_id` should be a more complex combination of numbers rather than a serial integer type. Each account is linked to an account type using a foreign key. This table is necessary because it tracks where customers store and move their money, which is central to banking operations and transaction analysis. We want to separate the cust`omer and `account` to allow for cases where one customer have multiple accounts with the same bank and one account is jointly owned by multiple customers (maybe family accounts).

*`customer_to_account` table*

This bridge table connects customers and accounts and handles the many-to-many relationship between them. A customer can own multiple accounts, and an account can be jointly owned by multiple customers. This table ensures proper normalization and allows flexible ownership structures without duplicating data. It includes a unique `customer_account_id` as the primary key, along with `customer_id` and `account_id` as foreign keys to the `customer` and `account` table. This design links customers to their respective accounts. 

*`transaction_type` table*

This table stores the different types of transactions that can occur in the bank system, such as deposits, withdrawals, or transfers. By separating transaction types into their own table, we avoid repeating the same transaction type names in the `transaction` table and keep the database normalized. Each transaction type is identified by a unique `transaction_type_id` (integer), which is the primary key, along with a `transaction_type` column (varchar) that contains the type of different transactions the bank offers. This design makes it easy to add new transaction types in the future without changing the main `transaction` table.

*`branch` table*

This table stores information about the bank’s branches. Each branch is identified by a unique `branch_id` (integer), which acts as the primary key. This table plays an important role because both transactions and loans are associated with specific branches. Having a separate branch table allows the bank to analyze activity, performance, and volume by branch without duplicating branch data across multiple tables. Although this table is simple in this dataset, we envision that in real life, this table will have more information like branch manager, branch location, and contact phone number,... 

*`transaction` table*

This table stores detailed information about each transaction made on a bank account. The table has a unique `transaction_id` as the primary key for each transaction and includes 2 foreign keys `account_id` and `branch_id` to indicate which account the transaction belongs to and which bank branch it took place at. It also has the transaction date, transaction type (linked to the `transaction_type` table with a foreign key), transaction amount, and the account balance after the transaction. This table is essential for tracking how money moves in and out of accounts over time. It supports important analyses such as spending behavior, account activity, fraud detection, and transaction history reviews.

*`loan_type` table*

This table stores the different types of loans offered by the bank, such as personal loans, auto loans, or mortgages. It separates loan categories from the main `loan` table to reduce redundancy and meet the normalization requirements. Each loan type is identified by a unique `loan_type_id` (integer), which is the primary key, along with a `loan_type` column (varchar) that describes the loan. This structure makes it easy to manage and expand loan offerings without modifying the `loan` table itself.

*`loan_status` table*

This table stores the possible statuses of a loan, such as approved, rejected, or closed. Each status has a unique `loan_status_id` (integer) as the primary key and a `loan_status` column (varchar) describing the status. Separating loan statuses into their own table keeps the `loan` table clean and normalized, and it allows the bank to easily track and analyze loan outcomes, approval rates, and rejection patterns. 

*`loan` table*

This table stores information about each loan applied for at the bank. Each loan is uniquely identified by a `loan_id`, which serves as the primary key. The table includes details such as loan amount, loan type (linked to the `loan_type` table with a foreign key), interest rate, loan term, loan date, loan status (linked to the `loan_status` table with a foreign key), and the branch associated with the loan (linked to the `branch` table with a foreign key). This table is important because it captures the bank’s lending activity and supports analysis related to credit risk, loan performance, and customer borrowing behavior.

*`customer_to_loan` table*

This bridge table connects customers and loans and handles the many-to-many relationship between them. A customer can apply for multiple loans, and a loan can involve multiple customers, such as in the case of joint loans. The table includes a unique `customer_loan_id` as the primary key, along with `customer_id` and `loan_id` as foreign keys. This design keeps the database normalized while allowing flexible loan ownership structures.

*`card_type` table*

This table stores the different types of credit cards offered by the bank, such as MasterCard, Visa, or AMEX. Each card type has a unique `card_type_id` (integer) as the primary key and a `card_type` column (varchar) with the name of each card type. Separating card types from the main `card` table avoids repeating card type names and makes it easier to introduce new card categories in the future.

*`card` table*

This table stores information about each credit card issued by the bank. Each card has a unique `card_id` as the primary key and includes details such as credit limit, current balance, minimum payment, payment due date, last payment date, reward points, and card type (linked to the `card_type` table with a foreign key). This table is necessary for tracking customer credit usage, repayment behavior, and overall credit exposure. It supports analyses related to credit risk, utilization, and customer spending habits.

*`customer_to_card` table*

This bridge table connects customers and credit cards and manages the many-to-many relationship between them. A customer can own multiple credit cards, and a credit card can be shared by multiple customers, such as in joint or family cards. The table includes a unique `customer_card_id` (integer) as the primary key, along with `customer_id` and `card_id` as foreign keys. This design allows flexible card ownership while keeping the data normalized and organized.

***Views and Functions***

*View: Identify inactive accounts*

According to definition, an account becomes inactive after 12 months with no customer-initiated transactions. In our database, since all the records of the latest transactions are from the year 2022 and 2023, this query returns all accounts available in our data, but in reality, it should return a smaller set of data. Besides `JOIN` clause, we used `AGE()` functions to compute the interval between two dates (in years, months, and days). This view is helpful for bank staff to identify inactive accounts and reach out to the card holders to conduct customer relationship management (CRM) and improve the transaction activities of the bank. 

*View: Recurring transactions/subscriptions*

This view looks into the recurring transactions by the same transaction amount and regular gaps between transaction dates. In the view, two `CTEs` and `PARTITION BY` function are utilized to identify past transactions that share the same amount. For the day gaps, we thought of potential monthly or weekly subscriptions, so it should be between 28 to 31 or is the multiplier of 7. This view is very powerful to analyze regular spending patterns either from the perspective of the bank or customer. This view can potentially empower a wealth management app. 

*Function: Calculate monthly interest*

 The function `fn_calculate_interest(ln_id INTEGER)` is necessary to centralize and standardize the interest calculation logic for loans. Instead of repeating the same formula (loan_amount * interest_rate / 100) across multiple queries or applications, the function encapsulates this business rule in a single, reusable database object. We have the `loan_id` as a parameter. When invoked, the function looks up the corresponding loan record based on the `loan_id` and returns the calculated interest amount, rounded to two decimal places. This ensures consistent interest calculations (for example, avoiding inconsistencies caused by different rounding practices), improves maintainability, and reduces the risk of calculation errors.

*View: Show the loan and interest of each customer*

This view can be useful for the bank to apply when they want to check how much interest their customers must pay each month when having a loan. For example, if a banker needs to notify a customer about their interest due for the current month, the view allows them to retrieve the interest amount directly without manually looking up the loan amount and interest rate or performing the calculation themselves. The view combines data from multiple normalized tables: customer (first and last name), loan (loan amount and loan term), `customer_to_loan` bridge table, and sub-table loan_status for categorical value lookup. It also integrates the interest calculation function above to calculate monthly interest for each customer's loan. We apply a filtering to ensure that interest is shown only for approved loans. The core functionality of the view is to simplify loan reporting and analysis, ensure consistent business logic, and improve usability for further queries and applications.

## 4.4 Analysis and Reflection Questions

### 4.4.1 Data Sourcing and Integration
We began the sourcing process by brainstorming project ideas that aligned with our shared interests and then examining available datasets to envision how their columns could be normalized into relational tables. Since both of us were interested in business-related topics, we focused our search on datasets in this domain. We encountered significant challenges in finding a dataset that was both interesting and suitable for normalization under the project requirements. We first tried to find datasets that have interesting topics to us, such as hotel bookings or rideshare data. Many of the datasets we explored lacked unique identifiers or meaningful dependencies needed to justify the creation of multiple tables. For example, in a hotel booking dataset we initially considered, we wanted to create a customer table, but the dataset did not include a reliable unique identifier for customers, as customers could share the same name, making normalization difficult. We also experimented with an Amazon books dataset, but it was extremely messy: date column contained edition information, many books were missing ISBNs, and author names were inconsistent (the same author appearing twice, one with middle name and the other not). While we recognize that handling messy, real-world data is an important skill, cleaning and transforming this dataset to a level suitable for normalization would have required extensive preprocessing. Given the time constraints of the course and project, we determined that this dataset was not practical for our purposes, though we would love to have opportunities to work on similar challenges in future projects.

Eventually, we selected a banking dataset, which was clean and well-structured, with atomic and indivisible values in each column. Although the dataset itself was suitable for normalization, we still faced challenges during database integration. One major challenge was learning how to write the `load_database` scripts in Python. We initially attempted to use Polars before switching to Pandas to write the code. A lot of the times, the code didn't work and the error messages were very vague, so we had to look up a lot of information online and went to multiple office hours to ensure we were on the right track. Another major challenge involved integrating data into our bridge tables. Specifically, the dataset is simplified that one customer only has one account, so the customer ID column in the dataset is acting as the account ID as well. However, to reflect a realistic banking scenario, we designed our schema to allow for a many-to-many relationship between customers and accounts. As a result, we created a separate `customer` and `account` table, with a surrogate primary key for the `account` table. When populating the `customer_to_account` bridge table, we could not rely on an account ID from the CSV file. Instead, we had to join the CSV data with the `account` table based on all relevant account attributes to correctly retrieve the generated account IDs. Being able to identify and implement this solution required a lot of thinking.

Our solution mostly revolves around thinking about the real world situation and the specific relationships/dependencies each table has, as well as consulting different resources, to ensure our data was appropriate and the integration can be completed successfully.

### 4.4.2 Design Reflection
Our data a fictional banking dataset from Kaggle, since getting real-world banking data is almost impossible due to concerns about data leakage or invasion of privacy. The fictional dataset is huge but very unrealistic, so there are some challenges we faced in trying to turn it into a normalized database. Specifically, each row in the dataset contains exactly one data point for every column, and each record appears only once. As a result, every customer in the dataset has only one account, makes only one transaction, applies for only one loan, and owns only one credit card. This forces all relationships between customer and account, transaction, loan, and card to appear as one-to-one in the raw data, even though many of these relationships should be one-to-many or many-to-many in real-world banking scenarios. Also, one customer might not have any transaction, not apply for any loan, or not own any credit card, but this dataset doesn't have any null values. So the challenge was to constantly think about the real-world scenario to write the code and ensure these relationships are correctly identified. The limitation of this simplified dataset also impacted the outcomes of some of our queries. For our 5th query, the view for recurring transactions, there is no record returned because one customer only has one transaction in this dataset. But we consider the real-world situation that there one customer can have repeated transactions with same amount in the case they have weekly or monthly subscriptions. Same for our 4th query, which identifies customers who have high transaction amount but have no credit card, for the purpose of finding potential credit card users and sending ads and benefits. However, because in this fictional dataset, every customer has a credit card and all the piece of related information is filled, nothing is returned after runing our 4th query.

Another challenge in achieving 3NF was handling categorical attributes. Initially, we did not normalize values such as loan status, loan type, account type, and transaction type. Upon further analysis, we realized these attributes represented shared classifications rather than being fully dependent on individual records, which would introduce transitive dependencies and redundancy. We resolved this by moving them into separate lookup tables and referencing them with foreign keys, improving consistency and indexing.

We also had to balance design complexity with practical functionality. For example, introducing multiple bridge tables and categorical lookup tables increased the number of joins required in queries and made data integration more challenging. However, we determined that this added complexity was justified because it preserved data integrity, prevented update anomalies, and aligned the database with real-world business rules rather than the simplifications of the fictional dataset.

### 4.4.3 Project Outcomes and Learning
This project helped us understand that good database design is not just turning a dataset into tables. One of the biggest takeaways was learning how important it is to think about real-world relationships and dependencies, rather than just copying the structure of the raw data. Designing the database ourselves and making sure it is compliance with 3NF showed us how normalization acutally reduces redundancy and improves data integrity. Instead of seeing them as simple storage systems, we now understand that databases are tools for enforcing business rules, supporting future data analysis processes, and enabling reliable decision-making. It made us realize how much thought goes into building databases that are actually useful in real-world applications.

In terms of SQL querying, we gained practical experience writing complex queries involving multiple joins, subqueries, views, and user-defined functions. One of the most valuable things we learned was how to think from an organizational perspective—what information is necessary, what business logic or rules should be built into the database, and what kinds of analysis the database should support. 

Overall, this project motivated us to continue developing our data management and data analysis skills, especially when working with more complex and less ideal datasets. It gave us a stronger foundation in database design and a clearer understanding of how databases are used to support real-world business needs.

## 4.5 Acknowledgments
We want to thank Prof. Benbow for his detailed guidance both in class and during offce hours and great enthusiathm in teaching this class. 

Sources used for completing the final project: Class exercise notes, [pandas guide](https://pandas.pydata.org/docs/index.html), ChatGPT for `load_database` script debugging and improving code format, Google, and StackOverflow.