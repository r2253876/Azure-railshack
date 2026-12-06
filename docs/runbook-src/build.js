const fs = require("fs");
const L = require("./lib");
const { d, FONT, BLUE } = L;
const { Document, Packer, Paragraph, TextRun, AlignmentType, LevelFormat, Header, Footer, PageNumber,
  TableOfContents, BorderStyle, PageBreak } = d;

const cover = [
  new Paragraph({ spacing: { before: 2400, after: 200 }, children: [new TextRun({ text: "RailShack on Azure", font: FONT, size: 60, bold: true, color: BLUE })] }),
  new Paragraph({ spacing: { after: 400 }, border: { bottom: { style: BorderStyle.SINGLE, size: 12, color: BLUE, space: 8 } },
    children: [new TextRun({ text: "End-to-end implementation runbook", font: FONT, size: 36, color: "333333" })] }),
  ...[
    "50 microservices on Azure Kubernetes Service",
    "Terraform shared modules · GitHub Actions · Argo CD (GitOps) · Istio · Key Vault",
    "Enterprise security · FinOps · Production dry run · Disaster recovery",
  ].map((t) => new Paragraph({ spacing: { after: 120 }, children: [new TextRun({ text: t, font: FONT, size: 24, color: "444444" })] })),
  new Paragraph({ spacing: { before: 1200, after: 80 }, children: [new TextRun({ text: "Audience: engineers new to DevOps. Every step is explained.", font: FONT, size: 22, italics: true })] }),
  new Paragraph({ spacing: { after: 80 }, children: [new TextRun({ text: "Region: Central India (primary), South India (DR)  ·  CI/CD: GitHub Actions", font: FONT, size: 22 })] }),
  new Paragraph({ spacing: { after: 80 }, children: [new TextRun({ text: "Version 1.0  ·  5 December 2026", font: FONT, size: 22 })] }),
  new Paragraph({ spacing: { before: 1400 }, children: [new TextRun({ text: "Based on RailShack by DevOps Shack (Apache-2.0). Adapted for Azure.", font: FONT, size: 18, color: "777777" })] }),
  new Paragraph({ children: [new PageBreak()] }),
  new Paragraph({ spacing: { after: 200 }, children: [new TextRun({ text: "Contents", font: FONT, size: 32, bold: true, color: BLUE })] }),
  new TableOfContents("Contents", { hyperlink: true, headingStyleRange: "1-2" }),
  new Paragraph({ children: [new TextRun({ text: "(If the contents list is empty, right-click it in Word and choose Update Field.)", font: FONT, size: 18, italics: true, color: "777777" })] }),
  new Paragraph({ children: [new PageBreak()] }),
];

const body = [...require("./content1")(), ...require("./content2")(), ...require("./content3")(), ...require("./content4")()];

const doc = new Document({
  creator: "RailShack platform team",
  title: "RailShack on Azure – End-to-end runbook",
  description: "Implementation runbook for RailShack on Azure AKS",
  features: { updateFields: true },
  styles: {
    default: { document: { run: { font: FONT, size: 22 }, paragraph: { spacing: { line: 276, lineRule: d.LineRuleType.AUTO } } } },
    paragraphStyles: [
      { id: "Heading1", name: "Heading 1", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 34, bold: true, color: BLUE }, paragraph: { spacing: { before: 240, after: 160 }, keepNext: true, outlineLevel: 0 } },
      { id: "Heading2", name: "Heading 2", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 27, bold: true, color: "2E5C8A" }, paragraph: { spacing: { before: 280, after: 120 }, keepNext: true, outlineLevel: 1 } },
      { id: "Heading3", name: "Heading 3", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 23, bold: true, color: "333333" }, paragraph: { spacing: { before: 200, after: 100 }, keepNext: true, outlineLevel: 2 } },
    ],
  },
  numbering: {
    config: [
      { reference: "bullets", levels: [
        { level: 0, format: LevelFormat.BULLET, text: "•", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 270 } } } },
        { level: 1, format: LevelFormat.BULLET, text: "–", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 1080, hanging: 270 } } } },
      ] },
      { reference: "steps", levels: [
        { level: 0, format: LevelFormat.DECIMAL, text: "%1.", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 360 } }, run: { bold: true, color: BLUE } } },
      ] },
    ],
  },
  sections: [{
    properties: { page: { size: { width: 11906, height: 16838 }, margin: { top: 1440, right: 1440, bottom: 1300, left: 1440, header: 600, footer: 600 } } },
    headers: { default: new Header({ children: [new Paragraph({ alignment: AlignmentType.RIGHT, children: [new TextRun({ text: "RailShack on Azure · Runbook", font: FONT, size: 16, color: "888888" })] })] }) },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER, children: [
      new TextRun({ text: "Page ", font: FONT, size: 16, color: "888888" }),
      new TextRun({ children: [PageNumber.CURRENT], font: FONT, size: 16, color: "888888" }),
      new TextRun({ text: " of ", font: FONT, size: 16, color: "888888" }),
      new TextRun({ children: [PageNumber.TOTAL_PAGES], font: FONT, size: 16, color: "888888" }),
    ] })] }) },
    children: [...cover, ...body],
  }],
});

Packer.toBuffer(doc).then((buf) => {
  fs.writeFileSync(process.argv[2] || "RailShack-Azure-Runbook.docx", buf);
  console.log("written");
});
