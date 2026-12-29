"""Convert ZAMBIA_MODULES TS to SQL — using naive bracket count since the file is well-formed."""
import re
import json
from pathlib import Path

TS_PATH = Path(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\seed-learning-zambia.ts")
JSON_PATH = Path(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\zambia-modules.json")
SQL_PATH = Path(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\migrations\20261012130000_zambia_literacy_seed.sql")


def esc(s):
    if s is None:
        return "NULL"
    return "'" + str(s).replace("'", "''") + "'"


# 1. Read the TS file
text = TS_PATH.read_text(encoding="utf-8")

# 2. Find the array using naive bracket count (file is well-formed)
m = re.search(r"const ZAMBIA_MODULES\s*=\s*\[", text)
start = m.end() - 1  # at the [
i = start
depth = 0
while i < len(text):
    c = text[i]
    if c == "[":
        depth += 1
    elif c == "]":
        depth -= 1
        if depth == 0:
            end = i
            break
    i += 1

arr_text = text[start:end+1]
print(f"Extracted array: {len(arr_text):,} chars")

# 3. Replace template literals `Role.X` with string "X"
# We need to be careful with template literal content that may contain quotes/backticks
# Use a simple state machine
out = []
i = 0
while i < len(arr_text):
    c = arr_text[i]
    if c == "`":
        # template literal
        j = i + 1
        parts = []
        while j < len(arr_text) and arr_text[j] != "`":
            if arr_text[j:j+2] == "${":
                # find matching }
                depth_e = 1
                k = j + 2
                while k < len(arr_text) and depth_e > 0:
                    if arr_text[k] == "{":
                        depth_e += 1
                    elif arr_text[k] == "}":
                        depth_e -= 1
                    elif arr_text[k] in ('"', "'"):
                        q = arr_text[k]
                        k += 1
                        while k < len(arr_text) and arr_text[k] != q:
                            if arr_text[k] == "\\":
                                k += 1
                            k += 1
                    k += 1
                expr = arr_text[j+2:k-1].strip()
                if expr.startswith("Role."):
                    parts.append('"Role_' + expr[5:] + '"')
                else:
                    parts.append('"' + expr + '"')
                j = k
            elif arr_text[j] == "\\":
                j += 1
                if j < len(arr_text):
                    parts.append(arr_text[j])
                    j += 1
            else:
                parts.append(arr_text[j])
                j += 1
        out.append("__T__" + "".join(parts) + "__ENDT__")
        i = j + 1
    else:
        out.append(c)
        i += 1

norm = "".join(out)

# Now wrap template-literal content in quotes — they're inside __T__...__ENDT__
# But we already have quoted parts inside, so we need to be careful
# Easiest: split on __T__ / __ENDT__ markers
def encode_template_content(content):
    """Content is what was inside backticks. Encode the text parts as JSON strings,
    leave the __ROLE__...__ parts alone (they'll be replaced later)."""
    # content may have things like '"Role_MEMBER"' (already-quoted) and plain text
    # We'll wrap in JSON quotes carefully
    # The simplest: just escape and quote
    return '"' + content.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'

# Replace __T__...__ENDT__ with quoted strings
result = []
i = 0
while i < len(norm):
    if norm[i:i+5] == "__T__":
        end = norm.index("__ENDT__", i)
        content = norm[i+5:end]
        result.append(encode_template_content(content))
        i = end + 7
    else:
        result.append(norm[i])
        i += 1
norm = "".join(result)

# Strip JS line comments (// ...) — but be careful inside template literals
# For our seed file, comments only appear outside template literals
# We'll use a simple state: comment starts with // and goes to end of line,
# but not inside strings/backticks
def strip_comments(s):
    out = []
    i = 0
    in_str = None  # ", ', or `
    in_line_comment = False
    while i < len(s):
        c = s[i]
        if in_line_comment:
            if c == "\n":
                in_line_comment = False
                out.append(c)
            i += 1
            continue
        if in_str:
            out.append(c)
            if c == "\\" and i+1 < len(s):
                out.append(s[i+1])
                i += 2
                continue
            if c == in_str:
                in_str = None
            i += 1
            continue
        if c in ('"', "'", "`"):
            in_str = c
            out.append(c)
            i += 1
            continue
        if c == "/" and i+1 < len(s) and s[i+1] == "/":
            in_line_comment = True
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)

norm = strip_comments(norm)

# Replace __Role_X__ with quoted role names
norm = re.sub(r'"Role_([A-Z_]+)"', r'"\1"', norm)
# Remove the __T__/__ENDT__ markers
norm = norm.replace("__T__", "").replace("__ENDT__", "")

# Add quotes around unquoted object keys
norm = re.sub(r"(?<![\"'])\b([a-zA-Z_]\w*)(?=\s*:)", r'"\1"', norm)
# Remove trailing commas
norm = re.sub(r",(\s*[}\]])", r"\1", norm)

JSON_PATH.write_text(norm, encoding="utf-8")
print(f"Normalized JSON written to {JSON_PATH} ({len(norm):,} chars)")

try:
    modules = json.loads(norm)
except json.JSONDecodeError as e:
    lines = norm.split("\n")
    ln = e.lineno - 1
    for i in range(max(0, ln-3), min(len(lines), ln+3)):
        marker = " <<<" if i == ln else "    "
        print(f"{i+1:5}{marker} {lines[i][:200]}")
    raise

print(f"\nParsed {len(modules)} modules")
for m in modules:
    print(f"  - {m['slug']}: {len(m['lessons'])} lessons, {len(m['quiz']['questions'])} questions")


# ---- Generate SQL ----
def gen_module_sql(m):
    slug = m["slug"]
    title = m["title"]
    summary = m["summary"]
    audience = m["audience"]
    order = m["order"]
    lessons = m["lessons"]
    quiz = m["quiz"]
    questions = quiz["questions"]

    audience_array_sql = "ARRAY[" + ", ".join(f"'{r}'::\"Role\"" for r in audience) + "]::\"Role\"[]"

    sql = [f"-- Module: {slug}"]
    sql.append("DO $$")
    sql.append("DECLARE")
    sql.append("  v_module_id UUID;")
    sql.append("  v_quiz_id UUID;")
    sql.append("  v_question_id UUID;")
    sql.append("BEGIN")
    sql.append("")
    sql.append(f"  INSERT INTO \"LearningModule\" (id, slug, title, summary, content, audience, \"isPublished\", \"order\", \"createdAt\", \"updatedAt\")")
    sql.append(f"  VALUES (gen_random_uuid(), {esc(slug)}, {esc(title)}, {esc(summary)}, {esc('See lessons for content.')}, {audience_array_sql}, true, {order}, NOW(), NOW())")
    sql.append("  ON CONFLICT (slug) DO UPDATE SET")
    sql.append("    title = EXCLUDED.title,")
    sql.append("    summary = EXCLUDED.summary,")
    sql.append("    audience = EXCLUDED.audience,")
    sql.append("    \"isPublished\" = EXCLUDED.\"isPublished\",")
    sql.append("    \"order\" = EXCLUDED.\"order\",")
    sql.append("    \"updatedAt\" = NOW()")
    sql.append("  RETURNING id INTO v_module_id;")
    sql.append("")

    sql.append("  DELETE FROM \"LearningLesson\" WHERE \"moduleId\" = v_module_id;")
    sql.append("")
    for lesson in lessons:
        sql.append(f"  INSERT INTO \"LearningLesson\" (id, \"moduleId\", \"order\", title, content, \"estimatedMin\")")
        sql.append(f"  VALUES (gen_random_uuid(), v_module_id, {lesson['order']}, {esc(lesson['title'])}, {esc(lesson['content'])}, {lesson['estimatedMin']});")
        sql.append("")

    sql.append("  DELETE FROM \"Quiz\" WHERE \"moduleId\" = v_module_id;")
    sql.append("")
    sql.append(f"  INSERT INTO \"Quiz\" (id, \"moduleId\", title, \"passingScore\", \"createdAt\")")
    sql.append(f"  VALUES (gen_random_uuid(), v_module_id, {esc(quiz['title'])}, {quiz['passingScore']}, NOW())")
    sql.append("  RETURNING id INTO v_quiz_id;")
    sql.append("")
    for q in questions:
        explanation_sql = "NULL" if not q.get("explanation") else esc(q["explanation"])
        sql.append(f"  INSERT INTO \"QuizQuestion\" (id, \"quizId\", \"order\", prompt, type, explanation, points)")
        sql.append(f"  VALUES (gen_random_uuid(), v_quiz_id, {q['order']}, {esc(q['prompt'])}, '{q['type']}'::\"QuizQuestionType\", {explanation_sql}, 1)")
        sql.append("  RETURNING id INTO v_question_id;")
        sql.append("")
        for o in q["options"]:
            sql.append(f"  INSERT INTO \"QuizOption\" (id, \"questionId\", text, \"isCorrect\", \"order\")")
            sql.append(f"  VALUES (gen_random_uuid(), v_question_id, {esc(o['text'])}, {str(o['isCorrect']).lower()}, {o['order']});")
        sql.append("")

    sql.append("END $$;")
    sql.append("")
    return "\n".join(sql)


sql = []
sql.append("-- Seed: 10 Zambia + civil-servant financial literacy modules")
sql.append("-- Run in Supabase SQL Editor. Idempotent (uses ON CONFLICT).")
sql.append("-- Generated from prisma/seed-learning-zambia.ts")
sql.append("")
sql.append("BEGIN;")
sql.append("")
sql.append("SET LOCAL statement_timeout = '5min';")
sql.append("")

for m in modules:
    sql.append(gen_module_sql(m))

sql.append("COMMIT;")
sql.append("")
sql.append("-- Verify")
sql.append("SELECT slug, title, \"order\" FROM \"LearningModule\" WHERE \"isPublished\" = true ORDER BY \"order\";")

SQL_PATH.parent.mkdir(parents=True, exist_ok=True)
SQL_PATH.write_text("\n".join(sql), encoding="utf-8")
print(f"\nWrote {SQL_PATH}")
print(f"Size: {SQL_PATH.stat().st_size:,} bytes")
print(f"Modules: {len(modules)}")
print(f"Total lessons: {sum(len(m['lessons']) for m in modules)}")
print(f"Total questions: {sum(len(m['quiz']['questions']) for m in modules)}")
