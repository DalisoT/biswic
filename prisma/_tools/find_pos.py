"""Find what's around the failing position 22183 in the output."""
text = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\_debug_final.txt", 'r', encoding='utf-8').read()
# char 22183 of the output
ctx_start = 22100
ctx_end = 22260
print("---chars 22100-22260---")
for k in range(ctx_start, min(len(text), ctx_end)):
    c = text[k]
    print(f"  pos {k}: U+{ord(c):04X} = {c!r}")
