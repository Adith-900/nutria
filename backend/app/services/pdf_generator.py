import io
from datetime import datetime
from reportlab.lib import colors
from reportlab.lib.pagesizes import letter
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, KeepTogether
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from typing import Dict, Any, List

def generate_nutrition_pdf(user_data: Dict[str, Any], targets: Dict[str, Any], recommendations: Dict[str, Any]) -> io.BytesIO:
    """
    Generate a professional PDF health report using ReportLab.
    Returns: BytesIO containing the PDF document.
    """
    buffer = io.BytesIO()
    doc = SimpleDocTemplate(
        buffer, 
        pagesize=letter,
        rightMargin=36, 
        leftMargin=36, 
        topMargin=36, 
        bottomMargin=36
    )

    styles = getSampleStyleSheet()
    
    # Custom Styles
    primary_color = colors.HexColor('#0D9488')   # Emerald Teal
    secondary_color = colors.HexColor('#1E3A8A') # Dark Navy Blue
    accent_color = colors.HexColor('#0284C7')    # Clinical Blue
    text_color = colors.HexColor('#1E293B')      # Slate Charcoal

    title_style = ParagraphStyle(
        'DocTitle',
        parent=styles['Heading1'],
        fontSize=24,
        leading=28,
        textColor=primary_color,
        spaceAfter=15,
        alignment=0 # Left
    )

    h2_style = ParagraphStyle(
        'DocSubTitle',
        parent=styles['Heading2'],
        fontSize=15,
        leading=18,
        textColor=secondary_color,
        spaceBefore=12,
        spaceAfter=8,
        keepWithNext=True
    )

    body_style = ParagraphStyle(
        'DocBody',
        parent=styles['BodyText'],
        fontSize=10,
        leading=14,
        textColor=text_color,
        spaceAfter=6
    )

    bold_body_style = ParagraphStyle(
        'DocBoldBody',
        parent=body_style,
        fontName='Helvetica-Bold'
    )

    header_table_style = ParagraphStyle(
        'HeaderTableText',
        parent=body_style,
        fontSize=9,
        leading=12,
        textColor=colors.white
    )

    story = []

    # --- PAGE 1: TITLE & PROFILE SUMMARY ---
    # Header Band
    header_data = [
        [
            Paragraph("<b>NUTRIDIET HEALTH REPORT</b>", ParagraphStyle('H1Title', parent=title_style, textColor=colors.white, fontSize=18, leading=22)),
            Paragraph(f"Date: {datetime.now().strftime('%Y-%m-%d')}<br/>Report ID: ND-{user_data.get('id', '0000')}", ParagraphStyle('H1Right', parent=header_table_style, alignment=2))
        ]
    ]
    header_table = Table(header_data, colWidths=[350, 190])
    header_table.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,-1), primary_color),
        ('ALIGN', (0,0), (-1,-1), 'LEFT'),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('TOPPADDING', (0,0), (-1,-1), 12),
        ('BOTTOMPADDING', (0,0), (-1,-1), 12),
        ('LEFTPADDING', (0,0), (-1,-1), 15),
        ('RIGHTPADDING', (0,0), (-1,-1), 15),
    ]))
    story.append(header_table)
    story.append(Spacer(1, 15))

    # User Profile Section
    story.append(Paragraph("User Profile & Health Status", h2_style))
    
    dob_str = user_data.get('date_of_birth')
    if isinstance(dob_str, datetime) or hasattr(dob_str, 'strftime'):
        dob_str = dob_str.strftime('%Y-%m-%d')
    else:
        dob_str = str(dob_str or 'N/A')

    profile_data = [
        [Paragraph("<b>Full Name:</b>", body_style), Paragraph(user_data.get('full_name', 'N/A'), body_style),
         Paragraph("<b>Gender:</b>", body_style), Paragraph(user_data.get('gender', 'N/A'), body_style)],
        [Paragraph("<b>Email:</b>", body_style), Paragraph(user_data.get('email', 'N/A'), body_style),
         Paragraph("<b>Date of Birth:</b>", body_style), Paragraph(dob_str, body_style)],
        [Paragraph("<b>Height:</b>", body_style), Paragraph(f"{user_data.get('height', 'N/A')} cm", body_style),
         Paragraph("<b>Weight:</b>", body_style), Paragraph(f"{user_data.get('weight', 'N/A')} kg", body_style)],
        [Paragraph("<b>Diet Preference:</b>", body_style), Paragraph(user_data.get('dietary_preference', 'NONE'), body_style),
         Paragraph("<b>Activity Level:</b>", body_style), Paragraph(user_data.get('activity_level', 'N/A'), body_style)],
        [Paragraph("<b>Conditions:</b>", body_style), Paragraph(", ".join(user_data.get('disease_conditions', []) or ["None"]), body_style),
         Paragraph("<b>Date Created:</b>", body_style), Paragraph(datetime.now().strftime('%Y-%m-%d'), body_style)]
    ]
    
    profile_table = Table(profile_data, colWidths=[100, 170, 100, 170])
    profile_table.setStyle(TableStyle([
        ('GRID', (0,0), (-1,-1), 0.5, colors.lightgrey),
        ('BACKGROUND', (0,0), (0,-1), colors.whitesmoke),
        ('BACKGROUND', (2,0), (2,-1), colors.whitesmoke),
        ('TOPPADDING', (0,0), (-1,-1), 6),
        ('BOTTOMPADDING', (0,0), (-1,-1), 6),
    ]))
    story.append(profile_table)
    story.append(Spacer(1, 15))

    # BMI and Calculations Section
    story.append(Paragraph("Personalized Nutrition Analysis", h2_style))
    
    bmi_val = targets.get('bmi', 0.0)
    bmi_cat = targets.get('bmi_category', 'Unknown')
    
    analysis_data = [
        [Paragraph("<b>Metric</b>", bold_body_style), Paragraph("<b>Value</b>", bold_body_style), Paragraph("<b>Target Recommendation Guidelines</b>", bold_body_style)],
        [Paragraph("Body Mass Index (BMI)", body_style), Paragraph(f"{bmi_val} ({bmi_cat})", body_style), Paragraph("Healthy range: 18.5 - 24.9 kg/m²", body_style)],
        [Paragraph("Daily Caloric Target", body_style), Paragraph(f"{targets.get('daily_calories', 0.0)} kcal", body_style), Paragraph("Calculated based on TDEE adjusted for health goals", body_style)],
        [Paragraph("Daily Protein Goal", body_style), Paragraph(f"{targets.get('daily_protein', 0.0)} g", body_style), Paragraph("Preserves lean muscles and matches kidney considerations", body_style)],
        [Paragraph("Daily Water Target", body_style), Paragraph(f"{targets.get('daily_water', 0.0)} Liters", body_style), Paragraph("Keeps body hydrated and balances renal load factors", body_style)]
    ]
    analysis_table = Table(analysis_data, colWidths=[150, 110, 280])
    analysis_table.setStyle(TableStyle([
        ('LINEBELOW', (0,0), (-1,0), 1.5, secondary_color),
        ('GRID', (0,1), (-1,-1), 0.5, colors.lightgrey),
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#EFF6FF')),
        ('TOPPADDING', (0,0), (-1,-1), 6),
        ('BOTTOMPADDING', (0,0), (-1,-1), 6),
    ]))
    story.append(analysis_table)
    story.append(Spacer(1, 15))

    # Avoid Foods & Recommended list
    story.append(Paragraph("Clinical Food Recommendations & Warnings", h2_style))
    
    rec_food_names = [f['name'] for f in recommendations.get('recommended_foods', [])]
    avoid_food_names = [f['name'] for f in recommendations.get('foods_to_avoid', [])]
    
    warning_data = [
        [Paragraph("<b>RECOMMENDED FOODS (BENEFICIAL)</b>", ParagraphStyle('RecText', parent=bold_body_style, textColor=colors.HexColor('#047857'))),
         Paragraph("<b>FOODS TO AVOID (RESTRICTED)</b>", ParagraphStyle('AvoidText', parent=bold_body_style, textColor=colors.HexColor('#B91C1C')))],
        [Paragraph(", ".join(rec_food_names) if rec_food_names else "No specific food recommendations", body_style),
         Paragraph(", ".join(avoid_food_names) if avoid_food_names else "No specific restrictions", body_style)]
    ]
    warning_table = Table(warning_data, colWidths=[270, 270])
    warning_table.setStyle(TableStyle([
        ('GRID', (0,0), (-1,-1), 0.5, colors.lightgrey),
        ('BACKGROUND', (0,0), (0,0), colors.HexColor('#ECFDF5')),
        ('BACKGROUND', (1,0), (1,0), colors.HexColor('#FEF2F2')),
        ('TOPPADDING', (0,0), (-1,-1), 8),
        ('BOTTOMPADDING', (0,0), (-1,-1), 8),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
    ]))
    story.append(warning_table)
    
    # Page Break for Meal Plan
    story.append(PageBreak())

    # --- PAGE 2: MEAL PLAN DETAIL ---
    story.append(Paragraph("Personalized Meal Plan Schedule", title_style))
    story.append(Paragraph("Below is a balanced structure compiled by the AI Engine matching your diagnostic requirements.", body_style))
    story.append(Spacer(1, 10))

    meal_plan = recommendations.get('meal_plan', {})
    
    # Render Meal Plan Table
    # Row for each meal type
    meal_rows = [
        [Paragraph("<b>Meal Time</b>", bold_body_style), Paragraph("<b>Food Selections</b>", bold_body_style), Paragraph("<b>Macro Estimate (C / P / F)</b>", bold_body_style), Paragraph("<b>Calories</b>", bold_body_style)]
    ]
    
    meal_keys = [("Breakfast", "breakfast"), ("Morning Snack", "morning_snack"), ("Lunch", "lunch"), ("Evening Snack", "evening_snack"), ("Dinner", "dinner")]
    
    for display_name, key in meal_keys:
        foods_in_meal = meal_plan.get(key, [])
        food_details_p = []
        c_tot, p_tot, f_tot, cal_tot = 0.0, 0.0, 0.0, 0.0
        
        for f in foods_in_meal:
            food_details_p.append(f"• {f.get('name')} ({f.get('serving_size')})")
            c_tot += float(f.get('carbohydrates', 0.0))
            p_tot += float(f.get('protein', 0.0))
            f_tot += float(f.get('fat', 0.0))
            cal_tot += float(f.get('calories', 0.0))
            
        foods_paragraph = Paragraph("<br/>".join(food_details_p) if food_details_p else "N/A", body_style)
        macro_text = Paragraph(f"Carbs: {round(c_tot, 1)}g<br/>Protein: {round(p_tot, 1)}g<br/>Fat: {round(f_tot, 1)}g", body_style)
        cal_text = Paragraph(f"<b>{round(cal_tot, 0)} kcal</b>", body_style)
        
        meal_rows.append([
            Paragraph(f"<b>{display_name}</b>", body_style),
            foods_paragraph,
            macro_text,
            cal_text
        ])

    meal_table = Table(meal_rows, colWidths=[100, 220, 130, 90])
    meal_table.setStyle(TableStyle([
        ('LINEBELOW', (0,0), (-1,0), 1.5, primary_color),
        ('GRID', (0,1), (-1,-1), 0.5, colors.lightgrey),
        ('BACKGROUND', (0,0), (-1,0), colors.whitesmoke),
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('TOPPADDING', (0,0), (-1,-1), 8),
        ('BOTTOMPADDING', (0,0), (-1,-1), 8),
    ]))
    story.append(meal_table)
    story.append(Spacer(1, 25))

    # Educational disclaimer
    story.append(Paragraph("<b>Disclaimer & Instructions:</b>", bold_body_style))
    story.append(Paragraph(
        "This health nutrition plan is generated through artificial intelligence models mapped against clinical nutrition guidelines. "
        "It is designed to serve as an advisory template. If you have severe renal, cardiac, or diabetic complications, please consult "
        "your personal physician or registered dietitian before executing massive dietary shifts. Keep hydrated and track your daily logs "
        "inside the NutriDiet application dashboard.", body_style
    ))

    # Build the document
    doc.build(story)
    buffer.seek(0)
    return buffer
