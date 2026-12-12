"""Convert a Markdown file to PDF (same name, .pdf) using Google Chrome.

Name: Sarah Munyana | ID: 29653 | Group: wed | Project: evcharge
Usage: python scripts/md_to_pdf.py docs/some_file.md
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import markdown

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
CSS = """
img { max-width: 100%; max-height: 105mm; border: 0.6pt solid #999; }
code { font-size: 8.6pt; background: #f3f3f3; }
@page { size: A4; margin: 13mm 16mm; }
body { font: 9.6pt/1.33 Helvetica, Arial, sans-serif; color: #111; }
h1 { font-size: 15pt; margin: 0 0 4pt; }  h2 { font-size: 12.5pt; margin: 8pt 0 4pt; }
p { margin: 0 0 5.5pt; }
table { border-collapse: collapse; width: 100%; margin: 3pt 0 7pt; }
th, td { border: 0.6pt solid #999; padding: 2pt 5pt; text-align: left; vertical-align: top; }
th { background: #eee; }  .pagebreak { break-after: page; }
"""

source = Path(sys.argv[1]).resolve()
target = source.with_suffix(".pdf")
body = markdown.markdown(source.read_text(encoding="utf-8"), extensions=["tables", "fenced_code"])
html = f"<!doctype html><meta charset='utf-8'><base href='{source.parent.as_uri()}/'><title>{source.stem}</title><style>{CSS}</style>{body}"

with tempfile.TemporaryDirectory() as tmp:
    page = Path(tmp) / "page.html"
    page.write_text(html, encoding="utf-8")
    subprocess.run(
        [CHROME, "--headless", "--disable-gpu", f"--user-data-dir={tmp}/profile",
         "--no-pdf-header-footer", f"--print-to-pdf={target}", page.as_uri()],
        check=True, capture_output=True, timeout=60,
    )
print(f"Wrote {target}")
