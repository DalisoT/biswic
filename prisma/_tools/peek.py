import re
text = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\migrations\20261012140000_zambia_literacy_seed\migration.sql", 'r', encoding='utf-8').read()

# Find the 'q AS' for the first quiz
m = re.search(r'  q AS \(\n    INSERT INTO "Quiz"', text)
if m:
    pos = m.start()
    # find closing of this CTE
    chunk = text[pos:pos+800]
    end = chunk.find('),')
    print(chunk[:end+2])

# Find first option CTE
print()
m = re.search(r'  o0 AS \(\n', text)
if m:
    pos = m.start()
    chunk = text[pos:pos+500]
    end = chunk.find('),')
    print(chunk[:end+2])

# Find 'final AS' and the closing
print()
m = re.search(r'  final AS', text)
if m:
    pos = m.start()
    chunk = text[pos:pos+200]
    print(chunk[:200])

# Count statements of each type
print()
print("INSERT INTO LearningModule:", text.count("INSERT INTO \"LearningModule\""))
print("INSERT INTO LearningLesson:", text.count("INSERT INTO \"LearningLesson\""))
print("INSERT INTO Quiz         :", text.count("INSERT INTO \"Quiz\""))
print("INSERT INTO QuizQuestion :", text.count("INSERT INTO \"QuizQuestion\""))
print("INSERT INTO QuizOption   :", text.count("INSERT INTO \"QuizOption\""))
print("DELETE FROM LearningLesson:", text.count("DELETE FROM \"LearningLesson\""))
print("DELETE FROM Quiz         :", text.count("DELETE FROM \"Quiz\""))
