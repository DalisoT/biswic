src = open(r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\seed-learning-zambia.ts", 'rb').read()
needle = "you're already in a debt spiral".encode('utf-8')
idx = src.find(needle)
print(f"found at byte {idx}")
print("---bytes---")
for k in range(idx + len(needle), idx + len(needle) + 30):
    print(f"  byte {k}: 0x{src[k]:02X}")
