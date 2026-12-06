// Helpers for building the runbook with docx-js.
const fs = require("fs");
const d = require("docx");
const { Paragraph, TextRun, Table, TableRow, TableCell, WidthType, ShadingType, BorderStyle,
  HeadingLevel, AlignmentType, ImageRun, PageBreak } = d;

const FONT = "Arial";
const MONO = "Consolas";
const BLUE = "1F4E79";
const CONTENT_W = 9026; // A4 with 1" margins, in DXA

let listInstance = 0;

// Inline markup: `code` and **bold**
function runs(text, base = {}) {
  const out = [];
  const parts = String(text).split(/(`[^`]+`|\*\*[^*]+\*\*)/g).filter((p) => p !== "");
  for (const p of parts) {
    if (p.startsWith("`") && p.endsWith("`")) {
      out.push(new TextRun({ text: p.slice(1, -1), font: MONO, size: base.size ? base.size - 2 : 20, color: "8B1A1A", shading: { type: ShadingType.CLEAR, fill: "F3F3F3", color: "auto" } }));
    } else if (p.startsWith("**") && p.endsWith("**")) {
      out.push(new TextRun({ text: p.slice(2, -2), bold: true, font: FONT, ...base }));
    } else {
      out.push(new TextRun({ text: p, font: FONT, ...base }));
    }
  }
  return out;
}

const H1 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, pageBreakBefore: true, children: [new TextRun({ text: t, font: FONT })] });
const H1n = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun({ text: t, font: FONT })] });
const H2 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun({ text: t, font: FONT })] });
const H3 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_3, children: [new TextRun({ text: t, font: FONT })] });
const P = (t, opts = {}) => new Paragraph({ spacing: { after: 120 }, ...opts, children: runs(t) });

function bullets(items, level = 0) {
  return items.map((t) => Array.isArray(t)
    ? bullets(t, level + 1)
    : new Paragraph({ numbering: { reference: "bullets", level }, spacing: { after: 60 }, children: runs(t) })).flat();
}

// Numbered steps; each call restarts at 1. Items may be strings or {t, code, note}
function steps(items) {
  listInstance += 1;
  const inst = listInstance;
  const out = [];
  for (const it of items) {
    const item = typeof it === "string" ? { t: it } : it;
    out.push(new Paragraph({ numbering: { reference: "steps", level: 0, instance: inst }, spacing: { before: 60, after: 60 }, children: runs(item.t) }));
    if (item.code) out.push(...code(item.code, 360));
    if (item.note) out.push(callout("tip", item.note, 360));
  }
  return out;
}

function code(text, indent = 0) {
  const lines = String(text).replace(/\n$/, "").split("\n");
  return lines.map((l, i) => new Paragraph({
    indent: { left: indent + 120, right: 120 },
    spacing: { before: i === 0 ? 80 : 0, after: i === lines.length - 1 ? 120 : 0, line: 252, lineRule: d.LineRuleType.AUTO },
    shading: { type: ShadingType.CLEAR, fill: "F4F6F8", color: "auto" },
    border: { left: { style: BorderStyle.SINGLE, size: 18, color: "9DB4CC", space: 6 } },
    keepLines: true,
    children: [new TextRun({ text: l === "" ? " " : l, font: MONO, size: 17, color: "1B1B1B" })],
  }));
}

const CALL = {
  tip: { label: "Tip: ", fill: "EAF4EA", line: "2E6B30" },
  note: { label: "Note: ", fill: "EAF1F8", line: "1F4E79" },
  warn: { label: "Warning: ", fill: "FCEDEA", line: "B03A2E" },
  why: { label: "Why: ", fill: "FFF6E5", line: "B07A1A" },
  check: { label: "Check: ", fill: "EEF0FA", line: "4B57A8" },
};
function callout(kind, text, indent = 0) {
  const c = CALL[kind];
  return new Paragraph({
    indent: { left: indent + 120, right: 120 },
    spacing: { before: 100, after: 140 },
    shading: { type: ShadingType.CLEAR, fill: c.fill, color: "auto" },
    border: { left: { style: BorderStyle.SINGLE, size: 24, color: c.line, space: 8 } },
    children: [new TextRun({ text: c.label, bold: true, font: FONT, color: c.line }), ...runs(text)],
  });
}

function table(headers, rows, widths, opts = {}) {
  const total = widths.reduce((a, b) => a + b, 0);
  const scale = CONTENT_W / total;
  const w = widths.map((x) => Math.floor(x * scale));
  w[w.length - 1] += CONTENT_W - w.reduce((a, b) => a + b, 0);
  const border = { style: BorderStyle.SINGLE, size: 4, color: "BFC7D1" };
  const borders = { top: border, bottom: border, left: border, right: border };
  const cell = (t, i, head, shade) => new TableCell({
    width: { size: w[i], type: WidthType.DXA },
    borders,
    shading: head ? { type: ShadingType.CLEAR, fill: BLUE, color: "auto" } : shade ? { type: ShadingType.CLEAR, fill: shade, color: "auto" } : undefined,
    margins: { top: 60, bottom: 60, left: 100, right: 100 },
    children: String(t).split("\n").map((line) => new Paragraph({ spacing: { after: 0 }, children: runs(line, head ? { bold: true, color: "FFFFFF", size: 19 } : { size: 19 }) })),
  });
  const trs = [new TableRow({ tableHeader: true, cantSplit: true, children: headers.map((h, i) => cell(h, i, true)) })];
  rows.forEach((r, ri) => {
    const bold = opts.boldLast && ri === rows.length - 1;
    trs.push(new TableRow({ cantSplit: true, children: r.map((c, i) => cell(bold ? `**${c}**` : c, i, false, bold ? "EAF1F8" : ri % 2 ? "FAFBFC" : null)) }));
  });
  return [new Table({ width: { size: CONTENT_W, type: WidthType.DXA }, columnWidths: w, rows: trs }), new Paragraph({ spacing: { after: 120 }, children: [] })];
}

function image(file, widthPx, caption) {
  const buf = fs.readFileSync(file);
  // PNG size from header
  const pw = buf.readUInt32BE(16), ph = buf.readUInt32BE(20);
  const h = Math.round(widthPx * ph / pw);
  const out = [new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 120, after: 60 }, children: [new ImageRun({ type: "png", data: buf, transformation: { width: widthPx, height: h }, altText: { title: caption, description: caption, name: caption } })] })];
  if (caption) out.push(new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 200 }, children: [new TextRun({ text: caption, italics: true, size: 18, font: FONT, color: "555555" })] }));
  return out;
}

const pb = () => new Paragraph({ children: [new PageBreak()] });

module.exports = { d, runs, H1, H1n, H2, H3, P, bullets, steps, code, callout, table, image, pb, FONT, BLUE, CONTENT_W };
