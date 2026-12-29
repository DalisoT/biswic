import re

text = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\migrations\20261012140000_zambia_literacy_seed\migration.sql", 'r', encoding='utf-8').read()

# Find $ chars not in $$ block markers
pat = re.compile(r'\$')
positions = [m.start() for m in pat.finditer(text)]
print(f"total $ positions: {len(positions)}")
print("first 20 with context:")
for pos in positions[:20]:
    ctx = text[max(0, pos-30):pos+30]
    print(f"  {pos}: {ctx!r}")

# Find apostrophe balance issue - check if any unescaped '
# All single quotes inside SQL string literals are escaped as ''
# The total raw count should equal 2x the number of string literal terminators + 2x the number of '' escapes (which is 4 per escape)
# Simpler check: ensure 'That's' etc. became 'That''s'
for pat_str in [r"That's", r"Don't", r"I'll", r"it's", r"won't"]:
    m = re.search(pat_str, text)
    if m:
        print(f"un-escaped {pat_str} FOUND at {m.start()}")
    else:
        print(f"{pat_str:15s}: clean (all escaped)")

# Look for the exact SQL output: That''s a mistake  
m = re.search(r"That''s a mistake", text)
print("That''s a mistake literal:", "OK" if m else "NOT FOUND")
