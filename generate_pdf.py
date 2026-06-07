#!/usr/bin/env python3
"""Generate a professional PDF from the API documentation markdown."""

import markdown
from weasyprint import HTML, CSS
import sys

# Read the markdown file
with open('API_Documentation.md', 'r', encoding='utf-8') as f:
    md_content = f.read()

# Convert markdown to HTML
html_body = markdown.markdown(
    md_content,
    extensions=['tables', 'fenced_code', 'toc', 'nl2br']
)

# Wrap in a full HTML document with professional styling
html_full = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>WASAC/REG Utility Billing System - API Documentation</title>
<style>
@page {{
    size: A4;
    margin: 2cm 1.5cm;
    @bottom-center {{
        content: "Page " counter(page) " of " counter(pages);
        font-size: 9pt;
        color: #666;
    }}
}}

body {{
    font-family: "Segoe UI", "Helvetica Neue", Arial, sans-serif;
    font-size: 10pt;
    line-height: 1.6;
    color: #333;
}}

h1 {{
    font-size: 22pt;
    color: #1a472a;
    border-bottom: 3px solid #1a472a;
    padding-bottom: 0.3em;
    margin-top: 0;
    page-break-before: avoid;
}}

h2 {{
    font-size: 16pt;
    color: #2c5e3e;
    border-bottom: 2px solid #2c5e3e;
    padding-bottom: 0.2em;
    margin-top: 1.5em;
    page-break-after: avoid;
}}

h3 {{
    font-size: 13pt;
    color: #3d7a52;
    margin-top: 1.2em;
    page-break-after: avoid;
}}

h4 {{
    font-size: 11pt;
    color: #4a8c60;
    margin-top: 1em;
}}

table {{
    width: 100%;
    border-collapse: collapse;
    margin: 1em 0;
    font-size: 9pt;
}}

th, td {{
    border: 1px solid #ccc;
    padding: 6px 8px;
    text-align: left;
}}

th {{
    background-color: #1a472a;
    color: white;
    font-weight: 600;
}}

tr:nth-child(even) {{
    background-color: #f5f5f5;
}}

code {{
    font-family: "Consolas", "Monaco", "Courier New", monospace;
    background-color: #f4f4f4;
    padding: 2px 5px;
    border-radius: 3px;
    font-size: 9pt;
    color: #c7254e;
}}

pre {{
    background-color: #f8f8f8;
    border: 1px solid #e1e1e1;
    border-radius: 5px;
    padding: 12px;
    overflow-x: auto;
    font-size: 8.5pt;
    line-height: 1.4;
    page-break-inside: avoid;
}}

pre code {{
    background: none;
    padding: 0;
    color: #333;
}}

blockquote {{
    border-left: 4px solid #1a472a;
    margin: 1em 0;
    padding: 0.5em 1em;
    background-color: #f0f7f2;
    font-style: italic;
}}

ul, ol {{
    margin: 0.8em 0;
    padding-left: 1.5em;
}}

li {{
    margin: 0.3em 0;
}}

.toc {{
    background: #f9f9f9;
    border: 1px solid #ddd;
    padding: 1em;
    margin-bottom: 2em;
}}

.toc ul {{
    list-style: none;
    padding-left: 0;
}}

.toc li {{
    margin: 0.2em 0;
}}

.toc a {{
    text-decoration: none;
    color: #2c5e3e;
}}

hr {{
    border: none;
    border-top: 2px solid #1a472a;
    margin: 2em 0;
}}

strong {{
    color: #1a472a;
}}

em {{
    color: #555;
}}
</style>
</head>
<body>
{html_body}
</body>
</html>
"""

# Write HTML to file for debugging (optional)
with open('API_Documentation.html', 'w', encoding='utf-8') as f:
    f.write(html_full)

# Generate PDF
print("Generating PDF...")
HTML(string=html_full).write_pdf('WASAC_REG_Utility_Billing_API_Documentation.pdf')
print("PDF generated successfully: WASAC_REG_Utility_Billing_API_Documentation.pdf")
