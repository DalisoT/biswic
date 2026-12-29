"""Find the source position around the error."""
src = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\seed-learning-zambia.ts", 'r', encoding='utf-8').read()
# Find "How to escape a debt spiral"
needle = "How to escape a debt spiral"
idx = src.find(needle)
print(f"found at: {idx}")
# Show 500 chars starting from there
print("---source excerpt---")
print(src[idx:idx+1000])
