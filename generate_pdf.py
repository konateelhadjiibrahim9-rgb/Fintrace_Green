#!/usr/bin/env python3
"""
Script pour générer le PDF de la documentation philosophique de FinTrace
Utilise markdown2 et weasyprint pour la conversion
"""

import os
import sys

try:
    import markdown2
    from weasyprint import HTML, CSS
    from weasyprint.text.fonts import FontConfiguration
except ImportError:
    print("Installation des dépendances nécessaires...")
    os.system("pip install markdown2 weasyprint")
    import markdown2
    from weasyprint import HTML, CSS
    from weasyprint.text.fonts import FontConfiguration

def generate_pdf():
    """Génère le PDF à partir du fichier Markdown"""
    
    # Chemins des fichiers
    md_file = "DOCUMENTATION_PHILOSOPHIQUE_FINTRACE.md"
    pdf_file = "DOCUMENTATION_PHILOSOPHIQUE_FINTRACE.pdf"
    
    print(f"📖 Lecture du fichier Markdown: {md_file}")
    
    # Lire le contenu Markdown
    with open(md_file, 'r', encoding='utf-8') as f:
        md_content = f.read()
    
    print("🔄 Conversion Markdown → HTML...")
    
    # Convertir Markdown en HTML
    html_content = markdown2.markdown(
        md_content,
        extras=[
            'tables',
            'fenced-code-blocks',
            'header-ids',
            'toc',
            'metadata',
            'strike',
            'task_list'
        ]
    )
    
    # Template HTML avec styles
    html_template = f"""
    <!DOCTYPE html>
    <html lang="fr">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Documentation Philosophique - FinTrace</title>
        <style>
            @page {{
                size: A4;
                margin: 2.5cm 2cm;
                @bottom-center {{
                    content: "Page " counter(page) " sur " counter(pages);
                    font-size: 10pt;
                    color: #666;
                }}
            }}
            
            body {{
                font-family: 'Georgia', 'Times New Roman', serif;
                line-height: 1.8;
                color: #333;
                font-size: 11pt;
                max-width: 100%;
            }}
            
            h1 {{
                color: #1a1a1a;
                font-size: 28pt;
                font-weight: bold;
                margin-top: 40pt;
                margin-bottom: 20pt;
                border-bottom: 3px solid #FFD700;
                padding-bottom: 10pt;
                page-break-before: always;
            }}
            
            h1:first-of-type {{
                page-break-before: avoid;
                text-align: center;
                border-bottom: none;
                color: #FFD700;
                font-size: 36pt;
                margin-top: 0;
            }}
            
            h2 {{
                color: #2c3e50;
                font-size: 20pt;
                font-weight: bold;
                margin-top: 30pt;
                margin-bottom: 15pt;
                border-left: 5px solid #FFD700;
                padding-left: 15pt;
            }}
            
            h3 {{
                color: #34495e;
                font-size: 16pt;
                font-weight: bold;
                margin-top: 20pt;
                margin-bottom: 10pt;
            }}
            
            h4 {{
                color: #555;
                font-size: 14pt;
                font-weight: bold;
                margin-top: 15pt;
                margin-bottom: 8pt;
            }}
            
            p {{
                text-align: justify;
                margin-bottom: 12pt;
            }}
            
            blockquote {{
                border-left: 4px solid #FFD700;
                padding-left: 20pt;
                margin-left: 0;
                font-style: italic;
                color: #555;
                background-color: #f9f9f9;
                padding: 15pt;
                margin: 20pt 0;
            }}
            
            code {{
                background-color: #f4f4f4;
                padding: 2pt 6pt;
                border-radius: 3pt;
                font-family: 'Courier New', monospace;
                font-size: 10pt;
                color: #c7254e;
            }}
            
            pre {{
                background-color: #f8f8f8;
                border: 1px solid #ddd;
                border-radius: 5pt;
                padding: 15pt;
                overflow-x: auto;
                margin: 15pt 0;
            }}
            
            pre code {{
                background-color: transparent;
                padding: 0;
                color: #333;
            }}
            
            table {{
                width: 100%;
                border-collapse: collapse;
                margin: 20pt 0;
                font-size: 10pt;
            }}
            
            th {{
                background-color: #FFD700;
                color: #1a1a1a;
                font-weight: bold;
                padding: 10pt;
                text-align: left;
                border: 1px solid #ddd;
            }}
            
            td {{
                padding: 8pt;
                border: 1px solid #ddd;
            }}
            
            tr:nth-child(even) {{
                background-color: #f9f9f9;
            }}
            
            ul, ol {{
                margin-left: 20pt;
                margin-bottom: 15pt;
            }}
            
            li {{
                margin-bottom: 8pt;
            }}
            
            strong {{
                color: #1a1a1a;
                font-weight: bold;
            }}
            
            em {{
                font-style: italic;
                color: #555;
            }}
            
            hr {{
                border: none;
                border-top: 2px solid #FFD700;
                margin: 30pt 0;
            }}
            
            .page-break {{
                page-break-after: always;
            }}
            
            .no-break {{
                page-break-inside: avoid;
            }}
        </style>
    </head>
    <body>
        {html_content}
    </body>
    </html>
    """
    
    print("🎨 Application des styles CSS...")
    
    # Configuration des polices
    font_config = FontConfiguration()
    
    print("📄 Génération du PDF...")
    
    # Générer le PDF
    HTML(string=html_template).write_pdf(
        pdf_file,
        font_config=font_config
    )
    
    print(f"✅ PDF généré avec succès: {pdf_file}")
    print(f"📊 Taille du fichier: {os.path.getsize(pdf_file) / 1024:.2f} KB")
    
    return pdf_file

if __name__ == "__main__":
    try:
        pdf_path = generate_pdf()
        print(f"\n🎉 Documentation philosophique disponible en PDF!")
        print(f"📁 Chemin: {os.path.abspath(pdf_path)}")
    except Exception as e:
        print(f"❌ Erreur lors de la génération du PDF: {e}")
        sys.exit(1)
