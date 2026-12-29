"""Quick verification of the generated SQL."""
import re

text = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\migrations\20261012140000_zambia_literacy_seed\migration.sql", 'r', encoding='utf-8').read()

# 1) escaped apostrophe check (sample: "That''s a mistake")
m = re.search(r"That's a mistake", text)
print("1) apostrophe escape (That's a mistake):", "OK" if m else "NOT FOUND")

# 2) em-dash survive? (U+2014)
print("2) em-dash count in output:", text.count("\u2014"))

# 3) dollar sign escaped properly
print("3) unescaped $ within string content (look for $ not followed by $, {, etc):", len(re.findall(r"\$(?!\$)", text)))

# 4) unescaped single quotes inside strings? Count: every literal starts with ' and ends with ', pair count should be even.
# Simple heuristic: count single quotes (excluding escaped '') — should be balanced.
# Find all '' (escaped) and unescape them, then count remaining '
unescaped = text.replace("''", "")
# At this point any string literal pair has even count of ' + ' openings. Let's just count raw ' chars.
print("4) total single-quote chars in raw text:", text.count("'"))

# 5) check lessons array elements (Lesson 1, 2, 3 for first module)
m = re.search(r"INSERT INTO \"LearningLesson\"[^;]+;", text, re.DOTALL)
print("5) first lesson INSERT found:", m is not None)
if m:
    snippet = m.group()[:400]
    print("   snippet:", snippet[:300])

# 6) check structure: count INSERTs
print("6) total INSERT INTO statements:", text.count("INSERT INTO"))

# 7) count BEGIN/DECLARE/DO/END/COMMIT
print("7a) BEGIN:", text.count("BEGIN;"))
print("7b) DO  :", text.count("DO $$"))
print("7c) END :", text.count("END $$;"))
print("7d) COMMIT:", text.count("COMMIT;"))

# 8) Specifically check the line: 'That''s a mistake' SQL literal
m2 = re.search(r"'That''s a mistake\.'", text)
print("8) That's a mistake. SQL literal:", "OK" if m2 else "NOT FOUND")

# 9) Quiz cascade delete query
print("9) QuizQuestion cascade delete count:", text.count("DELETE FROM \"QuizQuestion\""))
print("   expected: 10 (one per module)")
