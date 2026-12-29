"""Parse the migration SQL with pglast to find the actual syntax error."""
import sys
import pglast
from pglast import parser

SQL_PATH = r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\migrations\20261012140000_zambia_literacy_seed\migration.sql"

text = open(SQL_PATH, 'r', encoding='utf-8').read()
print(f"file size: {len(text):,} chars")

try:
    parsed = parser.parse_sql(text)
    print(f"parsed {len(parsed)} top-level statements")
except Exception as e:
    print(f"PARSE FAILED: {type(e).__name__}: {e}")
    sys.exit(1)
