text = open(r'C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\seed-learning-zambia.ts', encoding='utf-8').read()
idx = text.find("That")
while idx >= 0:
    snippet = text[idx:idx+30]
    if 'mistake' in snippet or 'see the' in snippet:
        print(f"Found at {idx}: {repr(snippet)}")
        # Also show in a more visible form
        h = snippet.encode('utf-8').hex()
        print(f"  hex: {h[:80]}")
    idx = text.find("That", idx+1)
