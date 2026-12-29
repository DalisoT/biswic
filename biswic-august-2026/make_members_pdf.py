"""Convert the BISWIC members CSV to a formatted PDF."""

import csv
import io
import sys
from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)


CSV_PATH = Path(
    r"C:\Users\RICHARD_TEMBO\.minimax\v2\assets\2026\09\26"
    r"\10-27-52-968-asset_20260926-102752-968_5f5b2a239431_833cee4f-"
    r"Supabase Snippet Untitled query.csv"
)
OUTPUT_PDF = Path(
    r"C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic\biswic-august-2026"
    r"\MEMBERS_REGISTER.pdf"
)


def parse_rows(csv_path: Path):
    """Read the members CSV and bucket rows by status / role."""
    with csv_path.open("r", encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        rows = [row for row in reader]
    return rows


def style_table(table, header_color, header_text=colors.white):
    table.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, 0), header_color),
                ("TEXTCOLOR", (0, 0), (-1, 0), header_text),
                ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                ("FONTSIZE", (0, 0), (-1, 0), 9),
                ("ALIGN", (0, 0), (-1, 0), "CENTER"),
                ("BOTTOMPADDING", (0, 0), (-1, 0), 6),
                ("TOPPADDING", (0, 0), (-1, 0), 6),
                ("BACKGROUND", (0, 1), (-1, -1), colors.whitesmoke),
                ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#f4f6fa")]),
                ("TEXTCOLOR", (0, 1), (-1, -1), colors.black),
                ("FONTNAME", (0, 1), (-1, -1), "Helvetica"),
                ("FONTSIZE", (0, 1), (-1, -1), 9),
                ("ALIGN", (0, 1), (0, -1), "CENTER"),
                ("ALIGN", (1, 1), (-1, -1), "LEFT"),
                ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
                ("BOTTOMPADDING", (0, 1), (-1, -1), 5),
                ("TOPPADDING", (0, 1), (-1, -1), 5),
                ("GRID", (0, 0), (-1, -1), 0.4, colors.lightgrey),
                ("LINEBELOW", (0, 0), (-1, 0), 1.2, header_color),
                ("LEFTPADDING", (0, 0), (-1, -1), 6),
                ("RIGHTPADDING", (0, 0), (-1, -1), 6),
            ]
        )
    )


def build_pdf(rows, output_path: Path):
    doc = SimpleDocTemplate(
        str(output_path),
        pagesize=A4,
        leftMargin=18 * mm,
        rightMargin=18 * mm,
        topMargin=20 * mm,
        bottomMargin=20 * mm,
        title="BISWIC Members Register",
        author="BISWIC (svc 106759)",
    )

    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        "Title",
        parent=styles["Title"],
        fontSize=20,
        leading=24,
        spaceAfter=10,
        textColor=colors.HexColor("#0f3b66"),
        alignment=1,
    )
    subtitle_style = ParagraphStyle(
        "Subtitle",
        parent=styles["Normal"],
        fontSize=11,
        leading=14,
        textColor=colors.grey,
        alignment=1,
        spaceAfter=18,
    )
    section_style = ParagraphStyle(
        "Section",
        parent=styles["Heading2"],
        fontSize=14,
        leading=18,
        spaceBefore=4,
        spaceAfter=8,
        textColor=colors.HexColor("#0f3b66"),
    )

    story = [
        Paragraph("BISWIC Members Register", title_style),
        Paragraph(
            "Brothers in Service Welfare, Land &amp; Investment Cooperative<br/>"
            "Generated from the live application on 26 September 2026",
            subtitle_style,
        ),
    ]

    # Partition by status
    active = [r for r in rows if r.get("status") == "ACTIVE" and r.get("isActive", "").lower() == "true"]
    inactive = [r for r in rows if r.get("isActive", "").lower() == "false"]
    left = [r for r in rows if r.get("status") == "LEFT"]

    # Bucket active members: officers vs regular members
    def role_rank(r):
        return 0 if r.get("role") != "MEMBER" else 1

    active_sorted = sorted(active, key=lambda r: (role_rank(r), r.get("role", ""), r["serviceNumber"]))
    officers = [r for r in active_sorted if r.get("role") != "MEMBER"]
    members = [r for r in active_sorted if r.get("role") == "MEMBER"]

    # Summary card
    summary_data = [
        ["Active members", str(len(members))],
        ["Active officers", str(len(officers))],
        ["Total ACTIVE", str(len(active))],
        ["Inactive (isActive=false)", str(len(inactive))],
        ["LEFT the cooperative", str(len(left))],
        ["Grand total", str(len(rows))],
    ]
    summary = Table(summary_data, colWidths=[60 * mm, 30 * mm])
    summary.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#eef3fb")),
                ("BOX", (0, 0), (-1, -1), 0.5, colors.HexColor("#0f3b66")),
                ("INNERGRID", (0, 0), (-1, -1), 0.25, colors.lightgrey),
                ("FONTNAME", (0, 0), (0, -1), "Helvetica-Bold"),
                ("FONTSIZE", (0, 0), (-1, -1), 10),
                ("ALIGN", (1, 0), (1, -1), "RIGHT"),
                ("ALIGN", (0, 0), (0, -1), "LEFT"),
                ("TOPPADDING", (0, 0), (-1, -1), 6),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
            ]
        )
    )
    story.append(summary)
    story.append(Spacer(1, 12))

    # Helper: build a table from rows
    def build_table(data_rows, header_color):
        data = [["#", "Service #", "Full Name", "Rank", "Role / Notes"]]
        for i, r in enumerate(data_rows, start=1):
            svc = r.get("serviceNumber", "").strip()
            notes_bits = []
            if r.get("status") == "LEFT":
                notes_bits.append("LEFT")
            if r.get("isActive", "").lower() == "false":
                notes_bits.append("inactive")
            notes = r.get("role", "") or "MEMBER"
            if notes_bits:
                notes = notes + "  (" + ", ".join(notes_bits) + ")"
            data.append(
                [
                    str(i),
                    svc,
                    (r.get("fullName", "") or "").strip(),
                    r.get("rank", "") or "",
                    notes,
                ]
            )
        tbl = Table(
            data,
            colWidths=[8 * mm, 25 * mm, 70 * mm, 16 * mm, 35 * mm],
            repeatRows=1,
        )
        style_table(tbl, header_color)
        return tbl

    # 1. Officers
    if officers:
        story.append(Paragraph("Committee &amp; Officers", section_style))
        story.append(build_table(officers, colors.HexColor("#0f3b66")))
        story.append(Spacer(1, 10))

    # 2. Members
    story.append(Paragraph("Members", section_style))
    story.append(build_table(members, colors.HexColor("#1d6f42")))
    story.append(Spacer(1, 10))

    # 3. Inactive members (isActive=false but no leftAt)
    if inactive:
        story.append(Paragraph("Inactive Members (isActive = false)", section_style))
        story.append(build_table(inactive, colors.HexColor("#8a6d00")))
        story.append(Spacer(1, 10))

    # 4. Members who left
    if left:
        story.append(Paragraph("Members Who Left the Cooperative", section_style))
        story.append(build_table(left, colors.HexColor("#9b1c1c")))

    # Footer
    def on_page(canvas, doc_):
        canvas.saveState()
        canvas.setFont("Helvetica", 8)
        canvas.setFillColor(colors.grey)
        canvas.drawString(
            18 * mm,
            12 * mm,
            "BISWIC Members Register  \u2022  Generated 26 September 2026",
        )
        canvas.drawRightString(
            A4[0] - 18 * mm,
            12 * mm,
            f"Page {doc_.page}",
        )
        canvas.restoreState()

    doc.build(story, onFirstPage=on_page, onLaterPages=on_page)


def main():
    rows = parse_rows(CSV_PATH)
    print(f"Loaded {len(rows)} member rows")
    OUTPUT_PDF.parent.mkdir(parents=True, exist_ok=True)
    build_pdf(rows, OUTPUT_PDF)
    print(f"Wrote PDF to {OUTPUT_PDF}")
    print(f"Size: {OUTPUT_PDF.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
