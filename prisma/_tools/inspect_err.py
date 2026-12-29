"""Inspect the bad position in the JSON output."""
text = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\_debug_final.txt", 'r', encoding='utf-8').read()
print("total chars:", len(text))
# Char 22183 area
print("---bytes around char 22183---")
for k in range(22170, 22200):
    c = text[k]
    print(f"  pos {k}: U+{ord(c):04X} = {c!r}")
