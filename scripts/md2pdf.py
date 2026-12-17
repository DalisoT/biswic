#!/usr/bin/env python
"""Render a markdown file to an A4 PDF with a clickable contents page, running header and
page numbers. Uses reportlab + markdown-it-py, both already installed on this machine.

Usage:
    python md2pdf.py <input.md> <output.pdf> [--title "Header text"]
"""
import re
import sys

from markdown_it import MarkdownIt
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas as pdfcanvas
from reportlab.platypus import (Paragraph, Spacer, Table, TableStyle, HRFlowable)
from reportlab.platypus.doctemplate import BaseDocTemplate, PageTemplate, Frame
from reportlab.platypus.tableofcontents import TableOfContents

PAGE_W, PAGE_H = A4
MARGIN_X = 18 * mm
MARGIN_TOP = 22 * mm
MARGIN_BOTTOM = 20 * mm
FRAME_W = PAGE_W - 2 * MARGIN_X

NAVY = colors.HexColor('#1e3a5f')
RULE = colors.HexColor('#cbd5e1')
MUTED = colors.HexColor('#64748b')

STYLES = {
    'H1': ParagraphStyle('H1', fontName='Helvetica-Bold', fontSize=17, leading=21,
                         textColor=NAVY, spaceBefore=2, spaceAfter=10),
    'H2': ParagraphStyle('H2', fontName='Helvetica-Bold', fontSize=12.5, leading=16,
                         textColor=NAVY, spaceBefore=14, spaceAfter=5),
    'H3': ParagraphStyle('H3', fontName='Helvetica-Bold', fontSize=10.5, leading=14,
                         textColor=NAVY, spaceBefore=10, spaceAfter=4),
    'H4': ParagraphStyle('H4', fontName='Helvetica-BoldOblique', fontSize=9.5, leading=13,
                         textColor=NAVY, spaceBefore=8, spaceAfter=3),
    'Body': ParagraphStyle('Body', fontName='Helvetica', fontSize=9.5, leading=13.6,
                           spaceAfter=6),
    'Quote': ParagraphStyle('Quote', fontName='Helvetica', fontSize=9.2, leading=13,
                            leftIndent=0, spaceAfter=0),
    'TocTitle': ParagraphStyle('TocTitle', fontName='Helvetica-Bold', fontSize=12.5, leading=16,
                               textColor=NAVY, spaceBefore=14, spaceAfter=5),
    'TblHead': ParagraphStyle('TblHead', fontName='Helvetica-Bold', fontSize=7.8, leading=10),
    'TblCell': ParagraphStyle('TblCell', fontName='Helvetica', fontSize=7.8, leading=10.2),
}


def esc(s):
    return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')


def prepare(text):
    text = text.replace('\u2610', '[ ]').replace('\u2611', '[x]')
    text = text.replace('\u2192', '->')
    text = text.replace('\u00a0', ' ')
    return text


def inline_markup(token):
    out = []
    for ch in (token.children or []):
        t = ch.type
        if t == 'text':
            out.append(esc(ch.content))
        elif t == 'strong_open':
            out.append('<b>')
        elif t == 'strong_close':
            out.append('</b>')
        elif t == 'em_open':
            out.append('<i>')
        elif t == 'em_close':
            out.append('</i>')
        elif t == 's_open':
            out.append('')
        elif t == 's_close':
            out.append('')
        elif t == 'code_inline':
            out.append('<font face="Courier" size="8">' + esc(ch.content) + '</font>')
        elif t == 'link_open':
            out.append('<link href="' + esc(ch.attrGet('href') or '') + '" color="#1d4ed8">')
        elif t == 'link_close':
            out.append('</link>')
        elif t == 'softbreak':
            out.append(' ')
        elif t == 'hardbreak':
            out.append('<br/>')
        else:
            out.append(esc(ch.content))
    return ''.join(out)


def make_table(rows):
    if not rows:
        return Spacer(1, 2)
    ncols = max(len(r) for r in rows)
    rows = [list(r) + [''] * (ncols - len(r)) for r in rows]

    lens = []
    for c in range(ncols):
        longest = 3
        for r in rows:
            plain = re.sub(r'<[^>]+>', '', r[c])
            longest = max(longest, len(plain))
        lens.append(longest)
    total = float(sum(lens))
    widths = [FRAME_W * (l / total) for l in lens]
    floor = FRAME_W * 0.07
    widths = [max(w, floor) for w in widths]
    scale = FRAME_W / sum(widths)
    widths = [w * scale for w in widths]

    data = []
    for ri, r in enumerate(rows):
        style = STYLES['TblHead'] if ri == 0 else STYLES['TblCell']
        data.append([Paragraph(cell, style) for cell in r])

    t = Table(data, colWidths=widths, repeatRows=1)
    t.setStyle(TableStyle([
        ('GRID', (0, 0), (-1, -1), 0.4, RULE),
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#f1f5f9')),
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('LEFTPADDING', (0, 0), (-1, -1), 4),
        ('RIGHTPADDING', (0, 0), (-1, -1), 4),
        ('TOPPADDING', (0, 0), (-1, -1), 3),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 3),
    ]))
    return t


def make_quote(text):
    t = Table([[Paragraph(text, STYLES['Quote'])]], colWidths=[FRAME_W])
    t.setStyle(TableStyle([
        ('LINEBEFORE', (0, 0), (0, -1), 2.2, NAVY),
        ('LEFTPADDING', (0, 0), (-1, -1), 10),
        ('RIGHTPADDING', (0, 0), (-1, -1), 4),
        ('TOPPADDING', (0, 0), (-1, -1), 5),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 5),
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
    ]))
    return t


def convert(tokens):
    story = []
    i = 0
    n = len(tokens)
    while i < n:
        t = tokens[i]

        if t.type == 'heading_open':
            level = int(t.tag[1])
            text = inline_markup(tokens[i + 1])
            story.append(Paragraph(text, STYLES.get('H%d' % level, 'H4')))
            i += 3
            continue

        if t.type == 'paragraph_open':
            story.append(Paragraph(inline_markup(tokens[i + 1]), STYLES['Body']))
            i += 3
            continue

        if t.type == 'hr':
            story.append(HRFlowable(width='100%', thickness=0.6, color=RULE,
                                    spaceBefore=4, spaceAfter=10))
            i += 1
            continue

        if t.type == 'table_open':
            j = i + 1
            rows = []
            while tokens[j].type != 'table_close':
                if tokens[j].type == 'tr_open':
                    cells = []
                    k = j + 1
                    while tokens[k].type != 'tr_close':
                        if tokens[k].type in ('th_open', 'td_open'):
                            inner = tokens[k + 1]
                            cells.append(inline_markup(inner) if inner.type == 'inline' else '')
                            k += 3
                            continue
                        k += 1
                    rows.append(cells)
                    j = k + 1
                    continue
                j += 1
            story.append(make_table(rows))
            story.append(Spacer(1, 8))
            i = j + 1
            continue

        if t.type == 'blockquote_open':
            j = i + 1
            parts = []
            while tokens[j].type != 'blockquote_close':
                if tokens[j].type == 'inline':
                    parts.append(inline_markup(tokens[j]))
                j += 1
            story.append(make_quote('<br/>'.join(parts)))
            story.append(Spacer(1, 8))
            i = j + 1
            continue

        if t.type in ('bullet_list_open', 'ordered_list_open'):
            ordered = t.type == 'ordered_list_open'
            close = 'ordered_list_close' if ordered else 'bullet_list_close'
            j = i + 1
            counter = 1
            while tokens[j].type != close:
                if tokens[j].type == 'list_item_open':
                    k = j + 1
                    parts = []
                    while tokens[k].type != 'list_item_close':
                        if tokens[k].type == 'inline':
                            parts.append(inline_markup(tokens[k]))
                        k += 1
                    bullet = ('%d.' % counter) if ordered else '\u2022'
                    story.append(Paragraph(' '.join(parts), STYLES['Body'], bulletText=bullet))
                    counter += 1
                    j = k + 1
                    continue
                j += 1
            i = j + 1
            continue

        i += 1
    return story


class DocTemplate(BaseDocTemplate):
    def __init__(self, filename, title):
        BaseDocTemplate.__init__(
            self, filename, pagesize=A4,
            leftMargin=MARGIN_X, rightMargin=MARGIN_X,
            topMargin=MARGIN_TOP, bottomMargin=MARGIN_BOTTOM,
            title=title, author='BISWIC')
        self.doc_title = title
        self._seq = 0
        frame = Frame(self.leftMargin, self.bottomMargin, self.width, self.height, id='body')
        self.addPageTemplates([PageTemplate(id='page', frames=[frame], onPage=self._on_page)])

    def build(self, *args, **kwargs):
        # multiBuild reuses this doc instance across passes, so the heading counter must
        # restart each pass or the TOC keys shift and the contents page never settles.
        self._seq = 0
        BaseDocTemplate.build(self, *args, **kwargs)

    def _on_page(self, canv, doc):
        canv.saveState()
        canv.setFont('Helvetica', 7.5)
        canv.setFillColor(MUTED)
        canv.drawString(MARGIN_X, PAGE_H - 14 * mm, self.doc_title)
        canv.setStrokeColor(colors.HexColor('#e2e8f0'))
        canv.setLineWidth(0.5)
        canv.line(MARGIN_X, PAGE_H - 16 * mm, PAGE_W - MARGIN_X, PAGE_H - 16 * mm)
        canv.restoreState()

    def afterFlowable(self, flowable):
        if isinstance(flowable, Paragraph):
            name = flowable.style.name
            if name in ('H1', 'H2', 'H3'):
                level = {'H1': 0, 'H2': 1, 'H3': 2}[name]
                text = flowable.getPlainText()
                self._seq += 1
                key = 'sec%d' % self._seq
                self.canv.bookmarkPage(key)
                self.canv.addOutlineEntry(text[:90], key, level, 0)
                self.notify('TOCEntry', (level, text, self.page, key))


class NumberedCanvas(pdfcanvas.Canvas):
    footer_title = ''

    def __init__(self, *args, **kwargs):
        pdfcanvas.Canvas.__init__(self, *args, **kwargs)
        self._saved = []

    def showPage(self):
        self._saved.append(dict(self.__dict__))
        self._startPage()

    def save(self):
        total = len(self._saved)
        for state in self._saved:
            self.__dict__.update(state)
            self.setFont('Helvetica', 7.5)
            self.setFillColor(MUTED)
            self.drawRightString(PAGE_W - MARGIN_X, 12 * mm, 'Page %d of %d' % (self._pageNumber, total))
            self.drawString(MARGIN_X, 12 * mm, self.footer_title)
            pdfcanvas.Canvas.showPage(self)
        pdfcanvas.Canvas.save(self)


def main():
    args = sys.argv[1:]
    if len(args) < 2:
        raise SystemExit('usage: md2pdf.py <input.md> <output.pdf> [--title TEXT]')
    src, out = args[0], args[1]
    title = 'BISWIC'
    if '--title' in args:
        title = args[args.index('--title') + 1]

    with open(src, 'r', encoding='utf-8') as fh:
        text = prepare(fh.read())

    md = MarkdownIt('commonmark').enable(['table', 'strikethrough'])
    tokens = md.parse(text)
    story = convert(tokens)

    toc = TableOfContents()
    toc.levelStyles = [
        ParagraphStyle(name='T0', fontName='Helvetica-Bold', fontSize=9, leading=15, spaceBefore=3),
        ParagraphStyle(name='T1', fontName='Helvetica', fontSize=8.5, leading=12.5, leftIndent=14),
        ParagraphStyle(name='T2', fontName='Helvetica', fontSize=8, leading=11, leftIndent=28),
    ]
    toc.dotsMinLevel = 0

    insert_at = None
    for idx, fl in enumerate(story):
        if isinstance(fl, HRFlowable):
            insert_at = idx + 1
            break
    if insert_at is None:
        insert_at = 1 if story else 0

    story[insert_at:insert_at] = [
        Paragraph('Contents', STYLES['TocTitle']),
        toc,
        Spacer(1, 6),
        HRFlowable(width='100%', thickness=0.6, color=RULE, spaceBefore=4, spaceAfter=10),
    ]

    NumberedCanvas.footer_title = title
    doc = DocTemplate(out, title)
    doc.multiBuild(story, canvasmaker=NumberedCanvas)

    print('wrote %s' % out)
    print('pages %d' % doc.page)


if __name__ == '__main__':
    main()
