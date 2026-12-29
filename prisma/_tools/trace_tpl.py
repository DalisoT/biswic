"""Trace the tokenizer around the failing position."""
import sys
sys.path.insert(0, r'C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma')
from ts_to_json import find_array_literal, tokenize_to_json

SRC = r'C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\seed-learning-zambia.ts'
text = open(SRC, 'r', encoding='utf-8').read()
start, end = find_array_literal(text, r'const ZAMBIA_MODULES\s*=\s*\[')
arr_text = text[start:end]

# Find the lesson "How to escape a debt spiral"
needle = "How to escape a debt spiral"
nidx = arr_text.find(needle)
print(f"in arr_text at char {nidx}")

# Walk through arr_text with state tracking, looking for where IN_TPL opens/closes
i = 0
n = len(arr_text)
state = "normal"
tpl_open_at = None
tpl_close_at = None
events = []
while i < n:
    c = arr_text[i]
    if state == "normal":
        if c == "`":
            state = "tpl"
            tpl_open_at = i
            events.append((i, "TPL_OPEN", c))
        elif c == "'":
            state = "sq"
            events.append((i, "SQ_OPEN", c))
        elif c == '"':
            state = "dq"
            events.append((i, "DQ_OPEN", c))
    elif state == "tpl":
        if c == "\\" and i + 1 < n:
            i += 2
            continue
        if c == "`":
            state = "normal"
            tpl_close_at = i
            events.append((i, "TPL_CLOSE", c))
        if c == "'" and i + 1 < n and arr_text[i + 1].isalpha():
            events.append((i, "CONTRACTION", c))
    elif state == "sq":
        if c == "\\" and i + 1 < n:
            i += 2
            continue
        if c == "'":
            if i + 1 < n and arr_text[i + 1].isalpha():
                events.append((i, "CONTRACTION_IN_SQ", c))
                i += 1
                continue
            state = "normal"
            events.append((i, "SQ_CLOSE", c))
    elif state == "dq":
        if c == "\\" and i + 1 < n:
            i += 2
            continue
        if c == '"':
            state = "normal"
            events.append((i, "DQ_CLOSE", c))
    i += 1

print(f"\nfirst 30 events:")
for ev in events[:30]:
    print(f"  pos {ev[0]:5d}: {ev[1]:25s} = {ev[2]!r}")

# Events around position nidx
print(f"\nevents around pos {nidx}:")
for ev in events:
    if abs(ev[0] - nidx) < 200:
        print(f"  pos {ev[0]:5d}: {ev[1]:25s} = {ev[2]!r}")

# Look for "answer" string in source - find if it's inside template
ans_idx = arr_text.find('"answer"', max(0, nidx - 1000))
print(f"\n\"answer\" in arr_text at: {ans_idx}")
if ans_idx > 0:
    print(f"context: {arr_text[ans_idx-30:ans_idx+50]!r}")
