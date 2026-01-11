import os
from dotenv import load_dotenv
import polars as pl
import pandas as pd
from sqlalchemy import create_engine, MetaData
from sqlalchemy_utils import database_exists, create_database

# Load environment variables from .env file
load_dotenv(override=True)

# Load data from CSV using Pandas
df_pd = pd.read_csv("banking.csv")

# Define database connection properties
username = os.getenv('PG_USERNAME')
password = os.getenv('PG_PASSWORD')
host     = os.getenv('PG_HOSTNAME')
port     = os.getenv('PG_PORTNUM')
database = 'project'

# Create the connection URL
connection_url = f"postgresql://{username}:{password}@{host}:{port}/{database}"

# Create an engine
engine = create_engine(connection_url)

# If database does not exist, create it
if not database_exists(engine.url):
    create_database(engine.url)

print(database_exists(engine.url))

# Instantiate metadata object and reflect existing tables
metadata = MetaData()
metadata.reflect(bind=engine)

''' Define a function to load data into the customer table '''
def load_customer():
    # Select and rename columns for the customer table
    customer_df = df_pd[
        ['Customer ID', 'First Name', 'Last Name', 'Age', 'Gender', 'Address', 'City', 'Contact Number', 'Email']
    ].rename(columns={
        'Customer ID': 'customer_id',
        'First Name': 'first_name',
        'Last Name': 'last_name',
        'Age': 'age',
        'Gender': 'gender',
        'Address': 'address',
        'City': 'city',
        'Contact Number': 'contact_number',
        'Email': 'email'
    }) 

    # Only get the unique customer information for the customer table
    customer_df = customer_df.drop_duplicates()

    # Load into SQL customer table
    customer_df.to_sql('customer', engine, if_exists='append', index=False)

''' Define a function to load data into the account_type table '''
def load_account_type():
    # Select unique account types and rename the column for the account_type table
    account_type_df = df_pd[['Account Type']].drop_duplicates().rename(columns={'Account Type': 'account_type'}) 

    # Load into SQL account_type table
    account_type_df.to_sql('account_type', engine, if_exists='append', index=False)
    
''' Define a function to load data into the transaction_type table '''
def load_transaction_type():
    # Select unique transaction types and rename the column for the transaction_type table
    transaction_type_df = df_pd[
        ['Transaction Type']].drop_duplicates().rename(columns={'Transaction Type': 'transaction_type'}) 

    # Load into SQL transaction_type table
    transaction_type_df.to_sql('transaction_type', engine, if_exists='append', index=False)

''' Define a function to load data into the branch table '''
def load_branch():
    # Select unique Branch ID values and rename the column for the branch table
    branch_df = df_pd[['Branch ID']].drop_duplicates().rename(columns={'Branch ID': 'branch_id'}) 
    branch_df = branch_df.sort_values('branch_id')

    # Load into SQL branch table
    branch_df.to_sql('branch', engine, if_exists='append', index=False)

''' Define a function to load data into the loan_type table '''
def load_loan_type():
    # Select unique loan types and rename the column for the loan_type table
    loan_type_df = df_pd[['Loan Type']].drop_duplicates().rename(columns={'Loan Type': 'loan_type'}) 

    # Load into SQL loan_type table
    loan_type_df.to_sql('loan_type', engine, if_exists='append', index=False)

''' Define a function to load data into the loan_status table '''
def load_loan_status():
    # Select unique loan status values and rename column for the loan_status table
    loan_status_df = df_pd[['Loan Status']].drop_duplicates().rename(columns={'Loan Status': 'loan_status'}) 

    # Load into SQL loan_status table
    loan_status_df.to_sql('loan_status', engine, if_exists='append', index=False)

''' Define a function to load data into the card_type table '''
def load_card_type():
    # Select unique card types and rename the column for the card_type table
    card_type_df = df_pd[['Card Type']].drop_duplicates().rename(columns={'Card Type': 'card_type'}) 

    # Load into SQL card_type table
    card_type_df.to_sql('card_type', engine, if_exists='append', index=False)

''' Define a function to load data into the account table '''
def load_account():
    # Select and rename the columns for the account table
    account_df = df_pd[
        ['Account Type', 'Account Balance', 'Date Of Account Opening', 'Last Transaction Date']
    ].rename(columns={
        'Account Type': 'account_type',
        'Account Balance': 'account_balance',
        'Date Of Account Opening': 'date_opened',
        'Last Transaction Date': 'last_transaction_date'
    }) 

    # Only get the unique account information for the account table
    account_df = account_df.drop_duplicates()

    # Normalize account_type column by merging with the account_type table to retrieve the matching IDs
    account_type_df = pd.read_sql('SELECT * FROM account_type', con=engine)
    account_df_merged = account_df.merge(account_type_df, on='account_type',how='left')

    # Select needed columns for the account table
    account_df_final = account_df_merged[['account_type_id', 'account_balance', 'date_opened', 'last_transaction_date']]
    
    # Load into SQL account table
    account_df_final.to_sql('account', engine, if_exists='append', index=False)

''' Define a function to load data into the customer_to_account table '''
def load_customer_to_account():
    # Prepare data related to the account table from CSV
    account_df = df_pd[
        ['Customer ID', 'Account Type', 'Account Balance',
         'Date Of Account Opening', 'Last Transaction Date']
    ].rename(columns={
        'Customer ID': 'customer_id',
        'Account Type': 'account_type',
        'Account Balance': 'account_balance',
        'Date Of Account Opening': 'date_opened',
        'Last Transaction Date': 'last_transaction_date'
    })

    # Ensure the date data types are consistent
    account_df['date_opened'] = pd.to_datetime(account_df['date_opened'])
    account_df['last_transaction_date'] = pd.to_datetime(account_df['last_transaction_date'])

    # Load account table (with auto-generated account_id)
    account_table_df = pd.read_sql('SELECT * FROM account', con=engine)

    # Ensure the date data types are consistent
    account_table_df['date_opened'] = pd.to_datetime(account_table_df['date_opened'])
    account_table_df['last_transaction_date'] = pd.to_datetime(account_table_df['last_transaction_date'])

    # Match each customer's account to the account_id from the normalized account table based on account attributes
    merged = account_df.merge(
        account_table_df,
        on=['account_balance', 'date_opened', 'last_transaction_date'],
        how='left'
    )

    # Select only needed columns and remove any duplicate pairs
    customer_to_account_df = merged[['customer_id', 'account_id']].drop_duplicates()

    # Load into SQL customer_to_account table
    customer_to_account_df.to_sql(
        'customer_to_account',
        engine,
        if_exists='append',
        index=False
    )

''' Define a function to load data into the loan table '''
def load_loan():
    # Select and rename the columns for the loan table
    loan_df = df_pd[
        ['Loan ID', 'Branch ID', 'Loan Amount', 'Loan Type', 'Interest Rate', 'Loan Term', 'Approval/Rejection Date', 'Loan Status']
    ].rename(columns={
        'Loan ID': 'loan_id',
        'Branch ID': 'branch_id',
        'Loan Amount': 'loan_amount',
        'Loan Type': 'loan_type',
        'Interest Rate': 'interest_rate',
        'Loan Term': 'loan_term',
        'Approval/Rejection Date': 'loan_date',
        'Loan Status': 'loan_status'
    })  

    # Only get the unique loan information for the loan table, and drop NA values (in case the customer does not take out any loan)
    loan_df = loan_df.drop_duplicates().dropna()

    # Normalize loan_type and loan_status columns by merging with the loan_type and loan_status tables to retrieve the matching IDs
    loan_type_df = pd.read_sql('SELECT * FROM loan_type', con=engine)
    loan_status_df = pd.read_sql('SELECT * FROM loan_status', con=engine)
    loan_df_merged = loan_df.merge(loan_type_df, on='loan_type', how='left').merge(loan_status_df, on='loan_status', how='left')

    # Select needed columns for the loan table
    loan_df_final = loan_df_merged[['loan_id', 'branch_id', 'loan_amount', 'loan_type_id', 'interest_rate', 'loan_term', 'loan_date', 'loan_status_id']]

    # Load into SQL loan table
    loan_df_final.to_sql('loan', engine, if_exists='append', index=False)

''' Define a function to load data into the customer_to_loan table '''
def load_customer_to_loan():

    # Select and rename the columns for the customer_to_loan table
    customer_to_loan_df = df_pd[['Customer ID', 'Loan ID']].rename(columns={'Customer ID': 'customer_id', 'Loan ID': 'loan_id'})

    # Remove any duplicate pairs and NULL values in case the customer does not have any loan
    customer_to_loan_df = customer_to_loan_df.drop_duplicates().dropna()

    # Load into SQL customer_to_loan table
    customer_to_loan_df.to_sql('customer_to_loan', engine, if_exists='append', index=False)

''' Define a function to load data into the card table '''
def load_card():
    
    # Select and rename the columns for the card table
    card_df = df_pd[
        ['CardID', 'Card Type', 'Credit Limit', 'Credit Card Balance', 'Minimum Payment Due', 'Payment Due Date', 'Last Credit Card Payment Date', 'Rewards Points']
    ].rename(columns={
        'CardID': 'card_id',
        'Card Type': 'card_type',
        'Credit Limit': 'credit_limit',
        'Credit Card Balance': 'credit_card_balance',
        'Minimum Payment Due': 'minimum_payment',
        'Payment Due Date': 'payment_due_date',
        'Last Credit Card Payment Date': 'last_payment_date',
        'Rewards Points': 'reward_points'
    }) 

    # Only get the unique card information for the card table and drop NA values (in case the customer does not have any credit card)
    card_df = card_df.drop_duplicates().dropna()

    # Normalize card_type column by merging with the card_type table to retrieve matching IDs
    card_type_df = pd.read_sql('SELECT * FROM card_type', con=engine)
    card_df_merged = card_df.merge(card_type_df, on='card_type',how='left')

    # Select needed columns for the card table
    card_df_final = card_df_merged[['card_id', 'card_type_id', 'credit_limit', 'credit_card_balance', 'minimum_payment', 
                                    'payment_due_date', 'last_payment_date', 'reward_points']]

    # Load into SQL account table
    card_df_final.to_sql('card', engine, if_exists='append', index=False)

''' Define a function to load data into the customer_to_card table '''
def load_customer_to_card():

    # Select and rename the columns for the customer_to_card table
    customer_to_card_df = df_pd[['Customer ID', 'CardID']].rename(columns={'Customer ID': 'customer_id', 'CardID': 'card_id'})

    # Remove any duplicate pairs and NULL values in case the customer does not have any credit card
    customer_to_card_df = customer_to_card_df.drop_duplicates().dropna()

    # Load into SQL card table
    customer_to_card_df.to_sql('customer_to_card', engine, if_exists='append', index=False)

''' Define a function to load data into the transaction table '''
def load_transaction():

    # Select and rename the columns for the transaction table
    transaction_df = df_pd[
        ['TransactionID', 'Account Balance', 'Date Of Account Opening', 'Last Transaction Date', 
         'Branch ID', 'Transaction Date', 'Transaction Type', 'Transaction Amount', 'Account Balance After Transaction']
    ].rename(columns={
        'TransactionID': 'transaction_id',
        'Account Balance': 'account_balance',
        'Date Of Account Opening': 'date_opened',
        'Last Transaction Date': 'last_transaction_date',
        'Branch ID': 'branch_id',
        'Transaction Date': 'transaction_date',
        'Transaction Type': 'transaction_type',
        'Transaction Amount': 'transaction_amount',
        'Account Balance After Transaction': 'account_balance_after'
    }) 

    # Only get the unique transaction information for the transaction table
    transaction_df = transaction_df.drop_duplicates()

    # Ensure the date data types are consistent
    transaction_df['date_opened'] = pd.to_datetime(transaction_df['date_opened'])
    transaction_df['last_transaction_date'] = pd.to_datetime(transaction_df['last_transaction_date'])

    # Normalize transaction_type column by merging with the transaction_type table to retrieve matching IDs
    transaction_type_df = pd.read_sql('SELECT * FROM transaction_type', con=engine)
    transaction_df = transaction_df.merge(transaction_type_df, on='transaction_type',how='left')

    # Load account table (with auto-generated account_id)
    account_table_df = pd.read_sql('SELECT * FROM account', con=engine)

    # Ensure the date data types are consistent
    account_table_df['date_opened'] = pd.to_datetime(account_table_df['date_opened'])
    account_table_df['last_transaction_date'] = pd.to_datetime(account_table_df['last_transaction_date'])

    # Match each transaction to its account with the corresponding account_id from the normalized account table based on account attributes
    merged = transaction_df.merge(account_table_df, on=['account_balance', 'date_opened', 'last_transaction_date'], how='left')

    # Select needed columns for the transaction table and remove any duplicates
    transaction_df_final = merged[['transaction_id', 'account_id', 'branch_id', 'transaction_date', 
                                   'transaction_type_id', 'transaction_amount', 'account_balance_after']].drop_duplicates()

    # Load data into SQL transaction table
    transaction_df_final.to_sql('transaction', engine, if_exists='append', index=False)

'''Define main function to load all the data into suitable tables in SQL'''  
def main():
    load_customer()
    load_account_type()
    load_transaction_type()
    load_branch() 
    load_loan_type()
    load_loan_status()
    load_card_type()
    load_account()
    load_customer_to_account()
    load_loan()
    load_customer_to_loan()
    load_card()
    load_customer_to_card()
    load_transaction()

if __name__ == '__main__':
    main()
