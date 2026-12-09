import argparse
import sys
import mysql.connector

parser = argparse.ArgumentParser(add_help=True, description="Script used for registering tag into database.")
parser.add_argument("--verbose", "-v", action ="store_true", help="Prints more information. Used for manual testing.")
parser.add_argument("user", help="Mysql user.")
parser.add_argument("password", help="Mysql user password.")
parser.add_argument("name", help="Name of tag.")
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

if verbose:
    print(f"Registering key {args.tag_hash} for tag {args.name}...")

# A tracker has one row in tags (its canonical key = the first key registered under that name)
# and one row in tag_keys per key (including the canonical one).
try:
    cursor.execute("SELECT tag_id FROM tag_keys WHERE hashed_key = %s", (args.tag_hash,))
    if cursor.fetchone():
        if verbose:
            print("Key already registered. Ignoring.")
        sys.exit(0)

    cursor.execute("SELECT id FROM tags WHERE name = %s", (args.name,))
    existing_tag = cursor.fetchone()

    if existing_tag:
        tag_id = existing_tag[0]
        if verbose:
            print(f"Tag already exists with id {tag_id}. Adding additional key.")
    else:
        cursor.execute("INSERT INTO tags (name, hashed_key) VALUES (%s, %s)", (args.name, args.tag_hash))
        tag_id = cursor.lastrowid
        if verbose:
            print(f"Created tag with id {tag_id}.")

    cursor.execute("INSERT INTO tag_keys (tag_id, hashed_key) VALUES (%s, %s)", (tag_id, args.tag_hash))
    my_database.commit()
    if verbose:
        print("Success!")

except mysql.connector.Error as e:
    print(f"Error: {e}")
