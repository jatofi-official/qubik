import argparse
import json
import sys
import mysql.connector

parser = argparse.ArgumentParser(add_help=True, description="Script used for inserting locations of a single tag into database. Expects data in json format.")
parser.add_argument("--verbose", "-v", action="count", default=0, help="-v prints inserted entries and a summary, -vv prints every step.")
parser.add_argument("user", help="Mysql user.")
parser.add_argument("password", help="Mysql user password.")
parser.add_argument("tag_hash", help="Hashed public key of tag.")
parser.add_argument("-host", default="localhost" ,help="Mysql host ip.")
parser.add_argument("-database", default="tag_tracker", help="Name of database.")

# Parsing arguments
args = parser.parse_args()

verbose = args.verbose 

# Creating database connection
my_database = mysql.connector.connect(
    host=args.host,
    user=args.user,
    password=args.password,
    database=args.database
)

cursor = my_database.cursor()

def insert_entry(entry):
    formatted_time = entry["time"].replace("T", " ")
    
    check_sql = "SELECT 1 FROM location_data WHERE time = %s AND hashed_key = %s LIMIT 1"
    cursor.execute(check_sql, (formatted_time, args.tag_hash))
    
    if cursor.fetchone():
        if verbose >= 2:
            print(f"Skipped for {formatted_time} - {args.tag_hash}. Already exists.")
        return "skipped"

    sql = "INSERT INTO location_data (time, hashed_key, latitude, longitude, accuracy, battery, confidence) VALUES (%s, %s, %s, %s, %s, %s, %s)"
    val = (formatted_time, args.tag_hash, entry["latitude"], entry["longitude"], entry["accuracy"], entry["battery"], entry["confidence"])
    
    try:
        cursor.execute(sql, val)
        my_database.commit()
        if verbose >= 2:
            print(f"Successfully inserted {formatted_time}")
        elif verbose:
            print(f"  Inserted {formatted_time} | {entry['latitude']}, {entry['longitude']} | acc {entry['accuracy']} m")
        return "inserted"
    except mysql.connector.Error as e:
        print(f"Error inserting {formatted_time}: {e}", file=sys.stderr)
        return "failed"
        

# One JSON object per line
if verbose >= 2:
    print("Reading input...")

entries = []
for line in sys.stdin:
    line = line.strip()
    if not line:
        continue
    try:
        entries.append(json.loads(line))
    except json.JSONDecodeError:
        print(f"Ignoring input that is not JSON: {line[:200]}", file=sys.stderr)

if not entries:
    if verbose:
        print("  No inputs.")
    sys.exit(0)

if verbose >= 2:
    print(f"Read {len(entries)} entries.")
    print("Inserting into database...")

# Inserting each json object, last received first
results = [insert_entry(entry) for entry in reversed(entries)]

if verbose:
    summary = f"  Inserted {results.count('inserted')}, skipped {results.count('skipped')}"
    if "failed" in results:
        summary += f", failed {results.count('failed')}"
    print(summary + ".")
