#!/bin/bash
# Override python3 to point to our actual python
cd /c/Python314

# Inline reformat logic to bypass make.sh's python3 detection issue
INPUT="C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\biswic-august-2026\RECONCILIATION_REPORT.md"
OUTPUT="C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\biswic-august-2026\RECONCILIATION_REPORT.pdf"

# Parse markdown to HTML using Python
/c/Python314/python.exe "C:\Users\RICHARD_TEMBO\.minimax\.builtin-skills\pdf\scripts\reformat_parse.py" --input "$INPUT" --out-html "/tmp/recon.html" --title "BISWIC Reconciliation Report" --accent "#1e40af"

# Render HTML to PDF using Playwright/Chromium
/c/Python314/python.exe "C:\Users\RICHARD_TEMBO\.minimax\.builtin-skills\pdf\scripts\render_html.cjs" --in "/tmp/recon.html" --out "$OUTPUT" --format A4
