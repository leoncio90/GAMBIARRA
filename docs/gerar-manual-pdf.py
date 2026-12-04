#!/usr/bin/env python3
"""Gera docs/Manual-GAMBIARRA.pdf a partir de docs/manual-gambiarra.md."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

import pymupdf
import markdown

DOCS_DIR = Path(__file__).resolve().parent
MD_PATH = DOCS_DIR / "manual-gambiarra.md"
HTML_PATH = DOCS_DIR / "_manual-render.tmp.html"
PDF_PATH = DOCS_DIR / "Manual-GAMBIARRA.pdf"

CHROME_CANDIDATES = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
]

CSS = """
@page {
  size: A4;
  margin: 18mm 16mm 18mm 16mm;
  @bottom-right {
    content: "Página " counter(page) " de " counter(pages);
    font-size: 9px;
    color: #64748b;
  }
}

* {
  box-sizing: border-box;
}

body {
  font-family: "Segoe UI", -apple-system, BlinkMacSystemFont, Roboto, Arial, sans-serif;
  color: #1e293b;
  font-size: 10.5pt;
  line-height: 1.5;
  margin: 0;
  padding: 0;
}

h1 {
  font-size: 20pt;
  color: #0f172a;
  border-bottom: 3px solid #2563eb;
  padding-bottom: 8px;
  margin-top: 0;
  margin-bottom: 14px;
}

h2 {
  font-size: 13.5pt;
  color: #1d4ed8;
  border-bottom: 1px solid #cbd5e1;
  padding-bottom: 4px;
  margin-top: 20px;
  margin-bottom: 10px;
  page-break-after: avoid;
}

h3 {
  font-size: 11pt;
  color: #0f172a;
  margin-top: 14px;
  margin-bottom: 6px;
  page-break-after: avoid;
}

p {
  margin: 6px 0 8px 0;
}

ul, ol {
  margin: 6px 0 10px 0;
  padding-left: 20px;
}

li {
  margin-bottom: 4px;
}

table {
  width: 100%;
  border-collapse: collapse;
  margin: 10px 0 14px 0;
  font-size: 9.2pt;
  page-break-inside: avoid;
}

th, td {
  border: 1px solid #cbd5e1;
  padding: 6px 8px;
  text-align: left;
  vertical-align: top;
}

th {
  background-color: #f1f5f9;
  color: #0f172a;
  font-weight: 600;
}

tr:nth-child(even) td {
  background-color: #f8fafc;
}

code {
  font-family: Consolas, "Cascadia Code", "Courier New", monospace;
  font-size: 9pt;
  background-color: #f1f5f9;
  color: #0f172a;
  padding: 1px 4px;
  border-radius: 3px;
}

pre {
  background-color: #0f172a;
  color: #e2e8f0;
  padding: 10px 12px;
  border-radius: 6px;
  overflow-x: auto;
  font-size: 8.8pt;
  line-height: 1.45;
  page-break-inside: avoid;
}

pre code {
  background-color: transparent;
  color: inherit;
  padding: 0;
}

blockquote {
  border-left: 4px solid #2563eb;
  background-color: #eff6ff;
  margin: 10px 0;
  padding: 8px 12px;
  color: #1e3a8a;
  border-radius: 0 4px 4px 0;
  page-break-inside: avoid;
}

hr {
  border: none;
  border-top: 1px solid #e2e8f0;
  margin: 14px 0;
}
"""


def find_chrome() -> str | None:
    for candidate in CHROME_CANDIDATES:
        if os.path.exists(candidate):
            return candidate
    return shutil.which("chrome") or shutil.which("google-chrome")


def build_html(md_text: str) -> str:
    body = markdown.markdown(
        md_text,
        extensions=["tables", "fenced_code", "sane_lists"],
    )
    return (
        "<!DOCTYPE html>\n"
        "<html lang=\"pt-BR\">\n"
        "<head>\n"
        "  <meta charset=\"utf-8\">\n"
        "  <title>Manual do Usuário — Servidor Doméstico</title>\n"
        f"  <style>{CSS}</style>\n"
        "</head>\n"
        f"<body>\n{body}\n</body>\n"
        "</html>\n"
    )


def render_with_chrome(chrome_bin: str, html_path: Path, pdf_path: Path) -> None:
    cmd = [
        chrome_bin,
        "--headless",
        "--disable-gpu",
        "--no-pdf-header-footer",
        f"--print-to-pdf={pdf_path}",
        html_path.resolve().as_uri(),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
    if proc.returncode != 0 or not pdf_path.exists() or pdf_path.stat().st_size == 0:
        raise RuntimeError(
            f"Chrome headless falhou (code={proc.returncode}): {proc.stderr or proc.stdout}"
        )


def main() -> int:
    if not MD_PATH.exists():
        print(f"ERRO: fonte não encontrada: {MD_PATH}", file=sys.stderr)
        return 1

    chrome_bin = find_chrome()
    if not chrome_bin:
        print("ERRO: Google Chrome não encontrado para gerar o PDF.", file=sys.stderr)
        return 1

    html_content = build_html(MD_PATH.read_text(encoding="utf-8"))
    HTML_PATH.write_text(html_content, encoding="utf-8")
    try:
        render_with_chrome(chrome_bin, HTML_PATH, PDF_PATH)
    finally:
        if HTML_PATH.exists():
            HTML_PATH.unlink()

    doc = pymupdf.open(PDF_PATH)
    pages = len(doc)
    sample = doc[0].get_text("text").strip().splitlines()[:3]
    doc.close()

    size_kb = PDF_PATH.stat().st_size / 1024
    print(f"OK: {PDF_PATH} ({pages} páginas, {size_kb:.1f} KB)")
    print(f"Capa: {' | '.join(sample)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
