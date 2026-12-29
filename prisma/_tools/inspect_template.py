"""Inspect what convert_templates_to_json_strings does to the file."""
import sys
sys.path.insert(0, r'C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma')
from ts_to_json import (
    find_array_literal,
    convert_templates_to_json_strings,
    strip_line_comments,
    convert_single_quoted_strings,
    replace_role_enums,
    quote_keys,
)

SRC = r'C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\prisma\seed-learning-zambia.ts'

text = open(SRC, 'r', encoding='utf-8').read()
arr = find_array_literal(text, r'const ZAMBIA_MODULES\s*=\s*\[')
arr_clean = strip_line_comments(arr)
arr2 = convert_templates_to_json_strings(arr_clean)
arr3 = convert_single_quoted_strings(arr2)
arr4 = replace_role_enums(arr3)
arr5 = quote_keys(arr4)
arr5 = arr5.rstrip().rstrip(";").rstrip()

# find "Anatomy" — should be in converted content for first lesson
idx = arr5.find('Anatomy')
print('Anatomy at:', idx)
if idx >= 0:
    print('--- context ---')
    # Walk back to find the start of "content": "..."
    start = arr5.rfind('"content":', max(0, idx - 200), idx)
    print('content tag at:', start)
    excerpt = arr5[start:start+500] if start >= 0 else 'NOT FOUND'
    print(excerpt)
    print()
    # Find "mistake" - show byte representation
    idx2 = arr5.find("That")
    print(f'That at: {idx2}')
    if idx2 >= 0:
        for k in range(idx2, idx2+15):
            c = arr5[k]
            print(f'  pos {k}: U+{ord(c):04X} = {c!r}')
