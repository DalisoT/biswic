import re

text = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\migrations\20261012140000_zambia_literacy_seed\migration.sql", 'r', encoding='utf-8').read()

# First Quiz INSERT
matches = list(re.finditer(r'INSERT INTO "Quiz"', text))
if matches:
    pos = matches[0].start()
    chunk = text[pos:pos+500]
    end = chunk.find(';')
    print('--- FIRST Quiz INSERT ---')
    print(chunk[:end+1])

print()
# First QuizQuestion INSERT
matches = list(re.finditer(r'INSERT INTO "QuizQuestion"', text))
if matches:
    pos = matches[0].start()
    chunk = text[pos:pos+900]
    end = chunk.find(';')
    print('--- FIRST QuizQuestion INSERT ---')
    print(chunk[:end+1])

print()
# First QuizOption
matches = list(re.finditer(r'INSERT INTO "QuizOption"', text))
if matches:
    pos = matches[0].start()
    chunk = text[pos:pos+500]
    end = chunk.find(';')
    print('--- FIRST QuizOption INSERT ---')
    print(chunk[:end+1])
