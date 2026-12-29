content = open(r'C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\seed-learning-zambia.ts', 'r', encoding='utf-8').read()
idx = content.find("That's a mistake")
if idx >= 0:
    print(f"found at {idx}")
    for k in range(idx, idx+25):
        c = content[k]
        print(f"  pos {k}: U+{ord(c):04X} = {c!r}")
else:
    print("not found")
