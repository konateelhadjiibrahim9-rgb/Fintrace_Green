#!/usr/bin/env python3
"""
Script simplifié pour générer le PDF de la documentation philosophique
Utilise reportlab qui fonctionne mieux sur Windows
"""

import os
import sys

try:
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
    from reportlab.lib.units import cm
    from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, PageBreak, Table, TableStyle
    from reportlab.lib import colors
    from reportlab.lib.enums import TA_JUSTIFY, TA_CENTER
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
except ImportError:
    print("Installation de reportlab...")
    os.system("pip install reportlab")
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
    from reportlab.lib.units import cm
    from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, PageBreak, Table, TableStyle
    from reportlab.lib import colors
    from reportlab.lib.enums import TA_JUSTIFY, TA_CENTER

def create_styles():
    """Crée les styles personnalisés pour le document"""
    styles = getSampleStyleSheet()
    
    # Style pour le titre principal
    styles.add(ParagraphStyle(
        name='CustomTitle',
        parent=styles['Heading1'],
        fontSize=24,
        textColor=colors.HexColor('#FFD700'),
        spaceAfter=30,
        alignment=TA_CENTER,
        fontName='Helvetica-Bold'
    ))
    
    # Style pour les titres de section
    styles.add(ParagraphStyle(
        name='CustomHeading1',
        parent=styles['Heading1'],
        fontSize=18,
        textColor=colors.HexColor('#1a1a1a'),
        spaceAfter=12,
        spaceBefore=12,
        fontName='Helvetica-Bold',
        borderColor=colors.HexColor('#FFD700'),
        borderWidth=2,
        borderPadding=5
    ))
    
    # Style pour les sous-titres
    styles.add(ParagraphStyle(
        name='CustomHeading2',
        parent=styles['Heading2'],
        fontSize=14,
        textColor=colors.HexColor('#2c3e50'),
        spaceAfter=10,
        spaceBefore=10,
        fontName='Helvetica-Bold'
    ))
    
    # Style pour le corps de texte
    styles.add(ParagraphStyle(
        name='CustomBody',
        parent=styles['BodyText'],
        fontSize=11,
        alignment=TA_JUSTIFY,
        spaceAfter=12,
        leading=16
    ))
    
    # Style pour les citations
    styles.add(ParagraphStyle(
        name='CustomQuote',
        parent=styles['BodyText'],
        fontSize=11,
        textColor=colors.HexColor('#555555'),
        leftIndent=20,
        rightIndent=20,
        spaceAfter=12,
        spaceBefore=12,
        borderColor=colors.HexColor('#FFD700'),
        borderWidth=2,
        borderPadding=10,
        backColor=colors.HexColor('#f9f9f9')
    ))
    
    return styles

def parse_markdown_to_pdf(md_file, pdf_file):
    """Parse le fichier Markdown et génère le PDF"""
    
    print(f"📖 Lecture du fichier: {md_file}")
    
    with open(md_file, 'r', encoding='utf-8') as f:
        content = f.read()
    
    print("🔄 Création du document PDF...")
    
    # Créer le document PDF
    doc = SimpleDocTemplate(
        pdf_file,
        pagesize=A4,
        rightMargin=2*cm,
        leftMargin=2*cm,
        topMargin=2*cm,
        bottomMargin=2*cm
    )
    
    # Créer les styles
    styles = create_styles()
    
    # Liste des éléments du document
    story = []
    
    # Parser le contenu ligne par ligne
    lines = content.split('\n')
    i = 0
    
    while i < len(lines):
        line = lines[i].strip()
        
        # Ignorer les lignes vides
        if not line:
            i += 1
            continue
        
        # Titre principal (# )
        if line.startswith('# ') and not line.startswith('## '):
            title = line[2:].strip()
            story.append(Paragraph(title, styles['CustomTitle']))
            story.append(Spacer(1, 0.5*cm))
        
        # Titre de section (## )
        elif line.startswith('## ') and not line.startswith('### '):
            heading = line[3:].strip()
            story.append(Spacer(1, 0.3*cm))
            story.append(Paragraph(heading, styles['CustomHeading1']))
            story.append(Spacer(1, 0.2*cm))
        
        # Sous-titre (### )
        elif line.startswith('### '):
            subheading = line[4:].strip()
            story.append(Paragraph(subheading, styles['CustomHeading2']))
            story.append(Spacer(1, 0.1*cm))
        
        # Citation (> )
        elif line.startswith('> '):
            quote = line[2:].strip()
            story.append(Paragraph(f"<i>{quote}</i>", styles['CustomQuote']))
            story.append(Spacer(1, 0.2*cm))
        
        # Ligne horizontale (---)
        elif line.startswith('---'):
            story.append(Spacer(1, 0.3*cm))
        
        # Liste à puces (- )
        elif line.startswith('- '):
            bullet = line[2:].strip()
            story.append(Paragraph(f"• {bullet}", styles['CustomBody']))
        
        # Texte normal
        else:
            if line and not line.startswith('**') and not line.startswith('|'):
                # Remplacer les balises markdown
                line = line.replace('**', '<b>').replace('**', '</b>')
                line = line.replace('*', '<i>').replace('*', '</i>')
                line = line.replace('`', '<font name="Courier">')
                line = line.replace('`', '</font>')
                
                story.append(Paragraph(line, styles['CustomBody']))
        
        i += 1
    
    print("📄 Génération du PDF...")
    
    # Construire le PDF
    doc.build(story)
    
    print(f"✅ PDF généré: {pdf_file}")
    print(f"📊 Taille: {os.path.getsize(pdf_file) / 1024:.2f} KB")

if __name__ == "__main__":
    try:
        md_file = "DOCUMENTATION_PHILOSOPHIQUE_FINTRACE.md"
        pdf_file = "DOCUMENTATION_PHILOSOPHIQUE_FINTRACE.pdf"
        
        parse_markdown_to_pdf(md_file, pdf_file)
        
        print(f"\n🎉 Documentation philosophique disponible!")
        print(f"📁 {os.path.abspath(pdf_file)}")
        
    except Exception as e:
        print(f"❌ Erreur: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
