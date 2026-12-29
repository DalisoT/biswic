"""Check what pglast actually parses vs. what it ignores."""
import pglast
from pglast import parser

text = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\migrations\20261012140000_zambia_literacy_seed\migration.sql", 'r', encoding='utf-8').read()

# Try parsing the full file
try:
    parsed = parser.parse_sql(text)
    print(f"full file: {len(parsed)} top-level statements")
    for i, stmt in enumerate(parsed):
        stmt_str = pglast.ast.node_value.get(stmt, '')
        print(f"  stmt {i}: type={type(stmt).__name__}")
except Exception as e:
    print(f"PARSE FAILED: {e}")

# Try parsing JUST the DO block body
do_block = """
DO $$
DECLARE
  v_module_id UUID;
  v_question_id UUID;
BEGIN
  -- module: foo
  INSERT INTO "LearningModule" ("slug", "title", "summary", "content", "audience", "isPublished", "order")
  VALUES
    ('test', 'Test', 'Summary', 'Content', ARRAY['MEMBER']::"Role"[], true, 1)
  ON CONFLICT ("slug") DO UPDATE SET
    "title" = EXCLUDED."title"
  RETURNING "id" INTO v_module_id;

  DELETE FROM "LearningLesson" WHERE "moduleId" = v_module_id;

  INSERT INTO "LearningLesson" ("moduleId", "order", "title", "content", "estimatedMin")
  VALUES (v_module_id, 1, 'L1', 'C1', 5);
END $$;
"""
print()
print("Minimal DO block test:")
try:
    parsed2 = parser.parse_sql(do_block)
    print(f"  parsed {len(parsed2)} statements")
except Exception as e:
    print(f"  PARSE FAILED: {e}")
