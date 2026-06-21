import pandas as pd
import sqlite3
import os

# Delete old database if exists
db_path = '../database/badge_access.db'

# This creates the folder if it doesn't exist
os.makedirs(os.path.dirname(db_path), exist_ok=True)

if os.path.exists(db_path):
    os.remove(db_path)
    print("Old database deleted")

# Create fresh database
conn = sqlite3.connect(db_path)

# CSV file path — update this to where you saved badge_events_clean.csv
csv_file = r"C:\Users\BIT\OneDrive\Desktop\Tatasteel\Analysis\Data\badge_events_clean.csv"

# Load CSV into dataframe
df = pd.read_csv(csv_file)

# Load into SQLite table
df.to_sql(
    'badge_events',
    conn,
    if_exists='replace',
    index=False
)

print(f'badge_events loaded successfully - {len(df)} rows')

conn.close()
print("\nAll tables loaded successfully")