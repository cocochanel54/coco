#!/usr/bin/env python3
"""Génère « Organisation de mariage » : tableau de bord, budget, invités, plan de table et rétroplanning
(version vierge à vendre + version remplie, offerte en bonus et pour les photos).

Usage : python3 build_mariage.py
Anglais : BOUTIQUE_LANG=en BOUTIQUE_CUR=USD python3 build_mariage.py   (ou GBP)
"""
import random
import sys
import datetime as dt
from pathlib import Path

from openpyxl.chart import DoughnutChart, Reference
from openpyxl.chart.series import DataPoint
from openpyxl.formatting.rule import CellIsRule, FormulaRule

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from commun import *  # noqa: E402,F403

OUT = out_dir(Path(__file__).parent)
NAME = T("Organisation de mariage", "Wedding Planner")
WEDDING = dt.date(2027, 6, 12)


def q(sheet):
    return f"'{sheet}'"


S_GUIDE = T("Mode d'emploi", "How to use")
S_TDB = T("Tableau de bord", "Dashboard")
S_BUD = "Budget"
S_INV = T("Invités", "Guests")
S_TAB = T("Plan de table", "Seating plan")
S_CHK = T("Rétroplanning", "Checklist")
S_LIS = T("Listes", "Lists")
TDB, BUD, INV, TAB, CHK, LIS = (q(s) for s in (S_TDB, S_BUD, S_INV, S_TAB, S_CHK, S_LIS))

DATE_REF = f"{TDB}!$B$6"
B0, B1 = 6, 35          # Budget : 30 postes
G0, G1 = 6, 305         # Invités : 300 lignes
T0, T1 = 6, 35          # Plan de table : 30 tables
K0, K1 = 6, 105         # Rétroplanning : 100 tâches

YES, NO, PENDING = T("Oui", "Yes"), T("Non", "No"), T("En attente", "Pending")
MENUS = T(["Viande", "Poisson", "Végétarien", "Enfant"], ["Meat", "Fish", "Vegetarian", "Kids"])
GROUPS = T(["Famille", "Amis", "Collègues", "Voisins", "Autre"],
           ["Family", "Friends", US_UK("Coworkers", "Colleagues"), US_UK("Neighbors", "Neighbours"), "Other"])
BOTH = T("Les deux", "Both")
P1_EX, P2_EX = T("Léa", "Emma"), T("Hugo", "James")


def guests(col):
    return f"{INV}!${col}${G0}:${col}${G1}"


# (poste, prestataire exemple, budget prévu, coût final, déjà payé)
BUDGET = [
    (T("Lieu de réception", "Venue"), T("Domaine des Tilleuls", "Willow Creek Barn"), 4500, 4800, 2400),
    (T("Traiteur", "Catering"), T("Saveurs & Co", "Taste & Co"), 6000, 6250, 1800),
    (T("Boissons", "Drinks & bar"), None, 1200, None, None),
    (T("Gâteau", "Cake"), T("Pâtisserie Durand", "Sweet Layers Bakery"), 400, 380, 100),
    (T("Photographe", "Photographer"), T("Lumière Photo", "Golden Hour Photo"), 1800, 1900, 600),
    (T("Vidéaste", "Videographer"), None, 1200, None, None),
    (T("DJ / musique", "DJ / music"), "DJ Max", 900, 850, 200),
    (T("Fleurs", "Flowers"), T("L'Atelier Floral", "Bloom Studio"), 700, None, None),
    (T("Décoration", "Decorations"), None, 500, None, None),
    (T("Robe & accessoires", "Dress & accessories"), T("Maison Blanche", "The Bridal Room"), 1500, 1650, 1650),
    (T("Costume", "Suit"), None, 600, 580, 580),
    (T("Alliances", "Wedding rings"), None, 800, 760, 760),
    (T("Coiffure & maquillage", "Hair & makeup"), None, 350, None, None),
    (T("Faire-part & papeterie", "Invitations & stationery"), None, 300, 280, 280),
    (T("Cérémonie", "Ceremony"), None, 200, None, None),
    (T("Transport", "Transportation"), None, 300, None, None),
    (T("Animations", "Entertainment"), None, 250, None, None),
    (T("Cadeaux invités", "Wedding favors"), None, 300, None, None),
    (T("Hébergement", "Accommodation"), None, 400, None, None),
    (T("Voyage de noces", "Honeymoon"), None, 3000, None, 500),
    (T("Divers", "Miscellaneous"), None, 500, None, None),
]

C_ORG, C_INVIT, C_LIEU, C_CERE, C_TRAIT, C_PREST, C_TENUE, C_DECO, C_PAP, C_BEAUTE, C_VOY, C_BUDG, C_JOUR = (
    T("Organisation", "Planning"), T("Invités", "Guests"), T("Lieu", "Venue"), T("Cérémonie", "Ceremony"),
    T("Traiteur", "Catering"), T("Prestataires", "Vendors"), T("Tenues", "Attire"), T("Déco", "Decor"),
    T("Papeterie", "Stationery"), T("Beauté", "Beauty"), T("Voyage", "Honeymoon"), "Budget",
    T("Jour J", "Wedding day"))
# (semaines avant le mariage, tâche, catégorie)
TASKS = [
    (52, T("Fixer la date et le budget global", "Set the date and the overall budget"), C_ORG),
    (52, T("Établir une première liste d'invités", "Draw up a first guest list"), C_INVIT),
    (50, T("Choisir les témoins", "Choose your wedding party"), C_ORG),
    (48, T("Visiter et réserver le lieu de réception", "Visit and book the reception venue"), C_LIEU),
    (48, T("Réserver la mairie ou le lieu de la cérémonie", "Book the ceremony venue and officiant"), C_CERE),
    (44, T("Choisir et réserver le traiteur", "Choose and book the caterer"), C_TRAIT),
    (44, T("Réserver le photographe", "Book the photographer"), C_PREST),
    (40, T("Réserver le DJ ou les musiciens", "Book the DJ or band"), C_PREST),
    (40, T("Envoyer les save-the-date", "Send save-the-dates"), C_INVIT),
    (36, T("Choisir la robe ou la tenue", "Choose the dress or outfit"), C_TENUE),
    (32, T("Réserver le vidéaste", "Book the videographer"), C_PREST),
    (32, T("Choisir le fleuriste", "Choose the florist"), C_DECO),
    (28, T("Prévoir l'hébergement des invités", "Arrange accommodation for guests"), C_INVIT),
    (26, T("Choisir le thème et la décoration", "Choose the theme and decorations"), C_DECO),
    (24, T("Commander les faire-part", "Order the invitations"), C_PAP),
    (24, T("Réserver la coiffure et le maquillage", "Book hair and makeup"), C_BEAUTE),
    (24, T("Choisir les tenues des témoins et des enfants d'honneur", "Choose outfits for the wedding party"),
     C_TENUE),
    (20, T("Réserver le voyage de noces", "Book the honeymoon"), C_VOY),
    (20, T("Déposer le dossier de mariage à la mairie", "Check the marriage license requirements"), C_CERE),
    (16, T("Choisir les alliances", "Choose the wedding rings"), C_TENUE),
    (16, T("Envoyer les faire-part", "Send the invitations"), C_INVIT),
    (16, T("Déguster le menu et choisir le gâteau", "Menu and cake tasting"), C_TRAIT),
    (12, T("Préparer la cérémonie (textes, musiques)", "Plan the ceremony (readings, music)"), C_CERE),
    (12, T("Essayage de la tenue", "Dress or outfit fitting"), C_TENUE),
    (10, T("Commander les cadeaux invités", "Order the wedding favors"), C_DECO),
    (8, T("Essai coiffure et maquillage", "Hair and makeup trial"), C_BEAUTE),
    (8, T("Relancer les invités qui n'ont pas répondu", "Chase guests who haven't replied"), C_INVIT),
    (6, T("Faire le plan de table", "Make the seating plan"), C_INVIT),
    (6, T("Confirmer le nombre de couverts au traiteur", "Confirm final numbers with the caterer"), C_TRAIT),
    (5, T("Récupérer les documents de la mairie", "Apply for the marriage license"), C_CERE),
    (4, T("Préparer le planning du jour J", "Write the wedding day timeline"), C_ORG),
    (4, T("Dernier essayage de la tenue", "Final fitting"), C_TENUE),
    (3, T("Confirmer tous les prestataires", "Confirm all vendors"), C_PREST),
    (2, T("Préparer les paiements des prestataires", "Prepare vendor payments and tips"), C_BUDG),
    (2, T("Imprimer menus, marque-places et plan de table", "Print menus, place cards and seating chart"), C_PAP),
    (1, T("Préparer la valise du voyage de noces", "Pack for the honeymoon"), C_VOY),
    (1, T("Préparer le kit de secours du jour J", "Pack a wedding day emergency kit"), C_ORG),
    (0, T("Profiter de votre journée !", "Enjoy your day!"), C_JOUR),
    (-2, T("Envoyer les remerciements", "Send thank-you cards"), C_INVIT),
    (-4, T("Récupérer les photos et la vidéo", "Get the photos and video"), C_PREST),
]

TABLES_EX = [(T("Paris", "Rose"), 10), (T("Lyon", "Lily"), 10), (T("Nantes", "Peony"), 8),
             (T("Bordeaux", "Tulip"), 8), (T("Lille", "Daisy"), 8), (T("Nice", "Orchid"), 8)]


def guests_exemple():
    rnd = random.Random(12)
    last = T(["Martin", "Bernard", "Dubois", "Thomas", "Robert", "Richard", "Petit", "Durand", "Leroy", "Moreau",
              "Simon", "Laurent", "Lefebvre", "Michel", "Garcia", "David", "Bertrand", "Roux", "Vincent",
              "Fournier", "Morel", "Girard", "André", "Mercier", "Dupont", "Lambert", "Bonnet", "François",
              "Legrand", "Garnier", "Faure", "Rousseau", "Blanc", "Guerin", "Muller", "Henry"],
             ["Smith", "Johnson", "Brown", "Taylor", "Miller", "Davis", "Wilson", "Moore", "Clark", "Lewis",
              "Walker", "Hall", "Young", "King", "Wright", "Scott", "Green", "Baker", "Adams", "Nelson",
              "Carter", "Mitchell", "Turner", "Parker", "Evans", "Edwards", "Collins", "Stewart", "Morris",
              "Murphy", "Cook", "Rogers", "Bell", "Cooper", "Ward", "Hughes"])
    first = T(["Julie", "Thomas", "Camille", "Nicolas", "Sophie", "Antoine", "Claire", "Lucas", "Manon", "Julien",
               "Chloé", "Maxime", "Sarah", "Pierre", "Laura", "Paul", "Marie", "Louis", "Inès", "Alexandre"],
              ["Olivia", "Liam", "Sophia", "Noah", "Ava", "Ethan", "Mia", "Lucas", "Grace", "Henry",
               "Chloe", "Jack", "Ella", "Daniel", "Lily", "Owen", "Zoe", "Ryan", "Ruby", "Leo"])
    sides = [P1_EX, P2_EX, BOTH]
    rows = []
    for i, ln in enumerate(last):
        kind = rnd.random()
        if kind < 0.45:
            a, b = rnd.sample(first, 2)
            name, n = f"{a} & {b} {ln}", 2
        elif kind < 0.8:
            name, n = f"{rnd.choice(first)} {ln}", 1
        else:
            name, n = T(f"Famille {ln}", f"The {ln} family"), rnd.choice([3, 4])
        side = sides[0] if i % 2 == 0 else sides[1]
        if rnd.random() < 0.12:
            side = BOTH
        group = GROUPS[0] if (n > 2 or rnd.random() < 0.3) else rnd.choice(GROUPS[1:4])
        r = rnd.random()
        answer = YES if r < 0.62 else (NO if r < 0.72 else None)
        menu = rnd.choice(MENUS[:3]) if answer == YES else None
        if answer == YES and n > 2:
            menu = MENUS[3]
        rows.append([name, side, group, n, None, CHECK if rnd.random() < 0.9 else None, answer, menu, None])
    # Placement des confirmés sur les 6 tables, en laissant les deux derniers foyers sans table
    caps = [c for _, c in TABLES_EX]
    yes_rows = [row for row in rows if row[6] == YES]
    for row in yes_rows[:-2]:
        if True:
            for t, cap in enumerate(caps):
                if cap >= row[3]:
                    row[8], caps[t] = t + 1, cap - row[3]
                    break
    return rows


def build(example: bool):
    wb = new_workbook(NAME)
    guide = wb.active
    guide.title = S_GUIDE
    tdb = wb.create_sheet(S_TDB)
    bud = wb.create_sheet(S_BUD)
    inv = wb.create_sheet(S_INV)
    tab = wb.create_sheet(S_TAB)
    chk = wb.create_sheet(S_CHK)
    lis = wb.create_sheet(S_LIS)
    build_listes(lis)
    build_tdb(tdb, example)
    build_budget(bud, example)
    build_invites(inv, example)
    build_tables(tab, example)
    build_checklist(chk, example)
    build_guide(guide, NAME, T("Tout votre mariage dans un seul fichier : budget, invités, plan de table et "
                               "rétroplanning, avec un tableau de bord qui se met à jour tout seul.",
                               "Your whole wedding in one file: budget, guests, seating plan and checklist, "
                               "with a dashboard that updates itself."), GUIDE_STEPS, GUIDE_TIPS)
    lis.sheet_state = "hidden"
    wb.active = 0
    return wb


def build_listes(ws):
    setup(ws, C_MUTED)
    put(ws, "A1", T("Côtés", "Sides"), f=font(bold=True))
    ws["A2"] = f'=IF({TDB}!$B$4="","{T("Côté 1", "Side 1")}",{TDB}!$B$4)'
    ws["A3"] = f'=IF({TDB}!$B$5="","{T("Côté 2", "Side 2")}",{TDB}!$B$5)'
    ws["A4"] = BOTH
    for col, title_, items in (("B", T("Groupes", "Groups"), GROUPS), ("C", T("Réponses", "Replies"),
                                                                       [YES, NO, PENDING]),
                               ("D", "Menus", MENUS)):
        put(ws, f"{col}1", title_, f=font(bold=True))
        for i, v in enumerate(items):
            ws[f"{col}{i + 2}"] = v


def build_tdb(ws, example):
    setup(ws, C_CORAL, {"A": 26, "B": 18, "C": 3, "D": 26, "E": 16, "F": 3, "G": 26, "H": 14, "J": 10})
    ws.merge_cells("A1:H1")
    put(ws, "A1", T('="Notre mariage"&IF(AND(B4<>"",B5<>"")," – "&B4&" & "&B5,"")',
                    '="Our wedding"&IF(AND(B4<>"",B5<>"")," – "&B4&" & "&B5,"")'), f=font(20, True, C_DARK))
    ws.row_dimensions[1].height = 34
    put(ws, "A2", T("Remplissez les cases jaunes : tout le reste se calcule à partir des autres onglets.",
                    "Fill in the yellow cells: everything else is calculated from the other tabs."),
        f=font(9, italic=True, color=C_MUTED))

    inputs = [(4, T("Prénom 1", "Partner 1"), P1_EX, None), (5, T("Prénom 2", "Partner 2"), P2_EX, None),
              (6, T("Date du mariage", "Wedding date"), WEDDING, DATE),
              (7, T("Lieu", "Venue"), T("Domaine des Tilleuls", "Willow Creek Barn"), None),
              (8, T("Budget total", "Total budget"), 27000, EUR0)]
    for row, label, value, fmt in inputs:
        put(ws, f"A{row}", label, f=font(bold=True))
        put(ws, f"B{row}", value if example else None, bg=C_INPUT, border=BOX, fmt=fmt, align=CENTER,
            f=font(bold=True))
    unlock(ws, "B4:B8")

    # Chiffres clés
    budget_left = f"B8-(SUM({BUD}!$F${B0}:$F${B1})+SUM({BUD}!$G${B0}:$G${B1}))"
    tile(ws, "A10", "A11", T("LE GRAND JOUR DANS", "THE BIG DAY IN"),
         '=IF(B6="","-",MAX(0,B6-TODAY()))', C_CORAL, C_CORAL_L, merge=("A10:B10", "A11:B11"),
         fmt=T('0" jours"', '0" days"'))
    tile(ws, "D10", "D11", T("BUDGET UTILISÉ", "BUDGET USED"),
         f'=IF(N(B8)=0,0,(SUM({BUD}!$F${B0}:$F${B1})+SUM({BUD}!$G${B0}:$G${B1}))/B8)', C_DARK, C_LIGHT,
         merge=("D10:E10", "D11:E11"), fmt=PCT)
    tile(ws, "G10", "G11", T("INVITÉS QUI ONT DIT OUI", "GUESTS WHO SAID YES"), '=H15&" / "&H14',
         C_GREEN, C_GREEN_L, merge=("G10:H10", "G11:H11"), fmt="General")
    ws.row_dimensions[10].height = 18
    ws.row_dimensions[11].height = 36

    # Prochaines tâches
    ws.merge_cells("A13:B13")
    header_row(ws, 13, 1, [T("Prochaines tâches", "Next tasks")], color=C_CORAL)
    ws["B13"].fill = fill(C_CORAL)
    for k in range(1, 7):
        r = 13 + k
        ws[f"J{r}"] = f'=IFERROR(SMALL({CHK}!$H${K0}:$H${K1},{k}),"")'
        ws[f"K{r}"] = f'=IF(J{r}="","",ROUND(MOD(J{r},1)*100000,0)-{K0 - 1})'
        put(ws, f"A{r}", f'=IF(K{r}="","",INDEX({CHK}!$B${K0}:$B${K1},K{r}))', bg=C_CALC, border=BOX,
            align=Alignment(vertical="center", wrap_text=True), f=font(9))
        put(ws, f"B{r}", f'=IF(K{r}="","",INDEX({CHK}!$E${K0}:$E${K1},K{r}))', bg=C_CALC, border=BOX, fmt=DATE,
            align=CENTER, f=font(9, True))
        ws.row_dimensions[r].height = 26
    ws.conditional_formatting.add("B14:B19", FormulaRule(formula=['AND(B14<>"",B14<TODAY())'],
                                                         font=Font(name=FONT, size=9, bold=True, color=C_CORAL)))
    for col in "JK":
        ws.column_dimensions[col].hidden = True
    put(ws, "A21", T("Tâches faites", "Tasks done"), f=font(bold=True))
    put(ws, "B21", f'=COUNTA({CHK}!$F${K0}:$F${K1})&" / "&COUNTA({CHK}!$B${K0}:$B${K1})', bg=C_CALC, border=BOX,
        align=CENTER, f=font(bold=True, color=C_GREEN))

    # Budget
    ws.merge_cells("D13:E13")
    header_row(ws, 13, 4, ["Budget"], color=C_DARK)
    ws["E13"].fill = fill(C_DARK)
    lines = [(T("Budget total", "Total budget"), "=B8"),
             (T("Prévu (tous les postes)", "Planned (all items)"), f"=SUM({BUD}!$D${B0}:$D${B1})"),
             (T("Engagé (devis signés)", "Committed (booked)"), f"=SUM({BUD}!$E${B0}:$E${B1})"),
             (T("Déjà payé", "Paid so far"), f"=SUM({BUD}!$F${B0}:$F${B1})"),
             (T("Reste à payer", "Still to pay"), f"=SUM({BUD}!$G${B0}:$G${B1})"),
             (T("Marge restante", "Budget left"), f"={budget_left}")]
    for i, (label, formula) in enumerate(lines):
        r = 14 + i
        put(ws, f"D{r}", label, bg=C_CALC, border=BOX, f=font(9, bold=i == 5))
        put(ws, f"E{r}", formula, bg=C_CALC, border=BOX, fmt=EUR0, f=font(bold=True, color=C_DARK))
    ws.conditional_formatting.add("E19", CellIsRule(operator="lessThan", formula=["0"],
                                                    font=Font(name=FONT, bold=True, color=C_CORAL)))

    # Invités
    ws.merge_cells("G13:H13")
    header_row(ws, 13, 7, [T("Invités (personnes)", "Guests (people)")], color=C_GREEN)
    ws["H13"].fill = fill(C_GREEN)
    people = guests("L")
    glines = [(T("Invités", "Invited"), f"=SUM({people})"),
              (T("Ont dit oui", "Said yes"), f'=SUMIF({guests("G")},"{YES}",{people})'),
              (T("Ont dit non", "Said no"), f'=SUMIF({guests("G")},"{NO}",{people})'),
              (T("En attente", "Pending"), "=H14-H15-H16"),
              (T("Faire-part envoyés (foyers)", "Invitations sent (households)"), f"=COUNTA({guests('F')})"),
              (T("Oui mais sans table", "Yes but no table yet"),
               f'=SUMIFS({people},{guests("G")},"{YES}",{guests("I")},"")')]
    for i, (label, formula) in enumerate(glines):
        r = 14 + i
        put(ws, f"G{r}", label, bg=C_CALC, border=BOX, f=font(9))
        put(ws, f"H{r}", formula, bg=C_CALC, border=BOX, fmt="0", align=CENTER, f=font(bold=True, color=C_DARK))
    put(ws, "G21", T("Menus (invités qui ont dit oui)", "Meals (guests who said yes)"), f=font(bold=True))
    for i, m in enumerate(MENUS):
        r = 22 + i
        put(ws, f"G{r}", m, bg=C_CALC, border=BOX, f=font(9))
        put(ws, f"H{r}", f'=SUMIFS({people},{guests("H")},"{m}",{guests("G")},"{YES}")', bg=C_CALC, border=BOX,
            fmt="0", align=CENTER, f=font(bold=True, color=C_DARK))

    ch = DoughnutChart()
    ch.title = T("Réponses des invités", "Guest replies")
    ch.add_data(Reference(ws, min_col=8, min_row=15, max_row=17))
    ch.set_categories(Reference(ws, min_col=7, min_row=15, max_row=17))
    s = ch.series[0]
    for idx, color in enumerate([C_GREEN, C_CORAL, "C9D3D8"]):
        pt = DataPoint(idx=idx)
        pt.graphicalProperties.solidFill = color
        pt.graphicalProperties.line.solidFill = "FFFFFF"
        s.dPt.append(pt)
    ch.holeSize = 55
    ch.roundedCorners = False
    ch.legend.position = "r"
    ch.legend.overlay = False
    ch.title.overlay = False
    ch.width, ch.height = 12, 6.5
    ws.add_chart(ch, "A23")
    ws.protection.sheet = True
    fit_width(ws, landscape=True)
    ws.page_setup.fitToHeight = 1


def build_budget(ws, example):
    setup(ws, C_DARK, {"A": 26, "B": 22, "C": 22, "D": 13, "E": 13, "F": 13, "G": 13, "H": 11, "I": 30})
    title(ws, "A1", T("Budget et prestataires", "Budget & vendors"),
          T("Notez le budget prévu pour chaque poste, puis le coût final quand le devis est signé, et ce que vous "
            "avez déjà payé.",
            "Enter the planned budget for each item, then the final cost once booked, and what you have "
            "already paid."), "A2")
    header_row(ws, B0 - 1, 1, T(["Poste", "Prestataire", "Contact", "Budget prévu", "Coût final", "Déjà payé",
                                 "Reste à payer", "Écart", "Notes"],
                                ["Item", "Vendor", "Contact", "Planned", "Final cost", "Paid", "Still to pay",
                                 "Difference", "Notes"]), height=30)
    for i, r in enumerate(range(B0, B1 + 1)):
        item, vendor, planned, final, paid = BUDGET[i] if i < len(BUDGET) else (None,) * 5
        put(ws, f"A{r}", item, bg=C_INPUT, border=BOX, f=font(bold=True))
        put(ws, f"B{r}", vendor if example else None, bg=C_INPUT, border=BOX)
        put(ws, f"C{r}", None, bg=C_INPUT, border=BOX, f=font(9))
        put(ws, f"D{r}", planned if example else None, bg=C_INPUT, border=BOX, fmt=EUR0)
        put(ws, f"E{r}", final if example else None, bg=C_INPUT, border=BOX, fmt=EUR0)
        put(ws, f"F{r}", paid if example else None, bg=C_INPUT, border=BOX, fmt=EUR0)
        put(ws, f"G{r}", f'=IF(A{r}="","",MAX(0,IF(N(E{r})>0,E{r},N(D{r}))-N(F{r})))', bg=C_CALC, border=BOX,
            fmt=EUR0, f=font(bold=True))
        put(ws, f"H{r}", f'=IF(OR(A{r}="",N(E{r})=0),"",E{r}-N(D{r}))', bg=C_CALC, border=BOX, fmt=EUR0)
        put(ws, f"I{r}", None, bg=C_INPUT, border=BOX, f=font(9, italic=True, color=C_MUTED))
    rt = B1 + 1
    put(ws, f"A{rt}", "Total", f=font(bold=True, color=C_DARK), bg=C_LIGHT, border=BOX)
    for col in "DEFGH":
        put(ws, f"{col}{rt}", f"=SUM({col}{B0}:{col}{B1})", f=font(bold=True, color=C_DARK), bg=C_LIGHT,
            border=BOX, fmt=EUR0)
    for col in "BCI":
        put(ws, f"{col}{rt}", None, bg=C_LIGHT, border=BOX)
    ws.conditional_formatting.add(f"H{B0}:H{rt}", CellIsRule(operator="greaterThan", formula=["0"],
                                                             font=Font(name=FONT, bold=True, color=C_CORAL)))
    ws.conditional_formatting.add(f"H{B0}:H{rt}", CellIsRule(operator="lessThan", formula=["0"],
                                                             font=Font(name=FONT, bold=True, color=C_GREEN)))
    put(ws, f"A{rt + 2}", T("« Reste à payer » utilise le coût final s'il est connu, sinon le budget prévu. "
                            "« Écart » : rouge = plus cher que prévu, vert = moins cher.",
                            "“Still to pay” uses the final cost when known, otherwise the planned budget. "
                            "“Difference”: red = over budget, green = under budget."),
        f=font(9, italic=True, color=C_MUTED))
    ws.freeze_panes = f"B{B0}"
    fit_width(ws, landscape=True)


def build_invites(ws, example):
    setup(ws, C_GREEN, {"A": 28, "B": 13, "C": 13, "D": 7, "E": 24, "F": 11, "G": 12, "H": 12, "I": 8,
                        "J": 20, "K": 9, "L": 6})
    title(ws, "A1", T("Liste des invités", "Guest list"),
          T("Une ligne par foyer (une personne, un couple ou une famille), avec le nombre de personnes.",
            "One row per household (a person, a couple or a family), with the number of people."), "A2")
    people = f"$L${G0}:$L${G1}"
    tile(ws, "A3", "A4", T("PERSONNES INVITÉES", "PEOPLE INVITED"), f"=SUM({people})", C_DARK, C_LIGHT, fmt="0")
    tile(ws, "B3", "B4", T("OUI", "YES"), f'=SUMIF($G${G0}:$G${G1},"{YES}",{people})', C_GREEN, C_GREEN_L,
         merge=("B3:C3", "B4:C4"), fmt="0")
    tile(ws, "D3", "D4", T("NON", "NO"), f'=SUMIF($G${G0}:$G${G1},"{NO}",{people})', C_CORAL, C_CORAL_L,
         merge=("D3:E3", "D4:E4"), fmt="0")
    tile(ws, "F3", "F4", T("EN ATTENTE", "PENDING"), "=A4-B4-D4", C_DARK, C_LIGHT, merge=("F3:H3", "F4:H4"),
         fmt="0")
    tile(ws, "I3", "I4", T("OUI SANS TABLE", "YES, NO TABLE"),
         f'=SUMIFS({people},$G${G0}:$G${G1},"{YES}",$I${G0}:$I${G1},"")', C_CORAL, C_CORAL_L,
         merge=("I3:K3", "I4:K4"), fmt="0")
    ws.row_dimensions[3].height = 18
    ws.row_dimensions[4].height = 30
    header_row(ws, G0 - 1, 1, T(["Nom", "Côté", "Groupe", "Pers.", "Adresse / contact", "Faire-part",
                                 "Réponse", "Menu", "Table", "Cadeau", "Merci"],
                                ["Name", "Side", "Group", "People", "Address / contact", "Invite sent",
                                 "Reply", "Meal", "Table", "Gift", "Thank-you"]), height=30)
    data = guests_exemple() if example else []
    for i, r in enumerate(range(G0, G1 + 1)):
        row = data[i] if i < len(data) else [None] * 9
        name, side, group, n, contact, sent, answer, menu, table = row
        for col, val, al in (("A", name, LEFT), ("B", side, CENTER), ("C", group, CENTER), ("D", n, CENTER),
                             ("E", contact, LEFT), ("F", sent, CENTER), ("G", answer, CENTER), ("H", menu, CENTER),
                             ("I", table, CENTER), ("J", None, LEFT), ("K", None, CENTER)):
            put(ws, f"{col}{r}", val, bg=C_INPUT, border=BOX, align=al,
                f=font(11, True, C_GREEN) if col in "FK" else font(bold=col == "A"))
        ws[f"L{r}"] = f'=IF(A{r}="",0,IF(N(D{r})=0,1,D{r}))'
    ws.column_dimensions["L"].hidden = True
    list_validation(ws, f"B{G0}:B{G1}", f"{LIS}!$A$2:$A$4", T("Choisissez dans la liste.", "Pick from the list."))
    list_validation(ws, f"C{G0}:C{G1}", f"{LIS}!$B$2:$B${len(GROUPS) + 1}", None, strict=False)
    list_validation(ws, f"G{G0}:G{G1}", f"{LIS}!$C$2:$C$4", T("Choisissez dans la liste.", "Pick from the list."))
    list_validation(ws, f"H{G0}:H{G1}", f"{LIS}!$D$2:$D${len(MENUS) + 1}", None, strict=False)
    for rng in (f"F{G0}:F{G1}", f"K{G0}:K{G1}"):
        dv = DataValidation(type="list", formula1=f'"{CHECK}"', allow_blank=True, showErrorMessage=False)
        dv.add(rng)
        ws.add_data_validation(dv)
    dv = DataValidation(type="whole", operator="between", formula1="1", formula2="30", allow_blank=True,
                        showErrorMessage=True, error=T("Un nombre de personnes, par exemple 2.",
                                                       "A number of people, for example 2."))
    dv.add(f"D{G0}:D{G1}")
    ws.add_data_validation(dv)
    ws.conditional_formatting.add(f"G{G0}:G{G1}", CellIsRule(operator="equal", formula=[f'"{YES}"'],
                                                             fill=fill(C_GREEN_L),
                                                             font=Font(name=FONT, bold=True, color=C_GREEN)))
    ws.conditional_formatting.add(f"G{G0}:G{G1}", CellIsRule(operator="equal", formula=[f'"{NO}"'],
                                                             font=Font(name=FONT, bold=True, color=C_CORAL)))
    ws.auto_filter.ref = f"A{G0 - 1}:K{G1}"
    ws.freeze_panes = f"B{G0}"
    fit_width(ws, landscape=True)


def build_tables(ws, example):
    setup(ws, C_GREEN, {"A": 9, "B": 24, "C": 10, "D": 16, "E": 14})
    title(ws, "A1", S_TAB, T("Donnez un nom et un nombre de places à chaque table, puis indiquez la table de "
                             "chaque invité dans l'onglet Invités.",
                             "Give each table a name and a number of seats, then set each guest's table "
                             "in the Guests tab."), "A2")
    people = guests("L")
    tile(ws, "A3", "A4", T("PLACES", "SEATS"), f"=SUM(C{T0}:C{T1})", C_DARK, C_LIGHT, merge=("A3:B3", "A4:B4"),
         fmt="0")
    tile(ws, "C3", "C4", T("PLACÉS", "SEATED"), f"=SUM(D{T0}:D{T1})", C_GREEN, C_GREEN_L,
         merge=("C3:D3", "C4:D4"), fmt="0")
    tile(ws, "E3", "E4", T("OUI SANS TABLE", "YES, NO TABLE"),
         f'=SUMIFS({people},{guests("G")},"{YES}",{guests("I")},"")', C_CORAL, C_CORAL_L, fmt="0")
    ws.row_dimensions[3].height = 18
    ws.row_dimensions[4].height = 30
    header_row(ws, T0 - 1, 1, T(["Table", "Nom de la table", "Places", "Invités placés", "Places libres"],
                                ["Table", "Table name", "Seats", "Guests seated", "Seats left"]), height=30)
    for i, r in enumerate(range(T0, T1 + 1)):
        tname, seats = TABLES_EX[i] if (example and i < len(TABLES_EX)) else (None, None)
        put(ws, f"A{r}", i + 1, bg=C_CALC, border=BOX, align=CENTER, f=font(bold=True, color=C_DARK))
        put(ws, f"B{r}", tname, bg=C_INPUT, border=BOX)
        put(ws, f"C{r}", seats, bg=C_INPUT, border=BOX, align=CENTER)
        put(ws, f"D{r}", f'=SUMIFS({people},{guests("I")},A{r},{guests("G")},"<>{NO}")', bg=C_CALC, border=BOX,
            align=CENTER, fmt="0;-0;\"-\"", f=font(bold=True))
        put(ws, f"E{r}", f'=IF(N(C{r})=0,"",C{r}-D{r})', bg=C_CALC, border=BOX, align=CENTER, fmt="0")
    ws.conditional_formatting.add(f"E{T0}:E{T1}", CellIsRule(operator="lessThan", formula=["0"],
                                                             font=Font(name=FONT, bold=True, color=C_CORAL)))
    put(ws, f"A{T1 + 2}", T("Places libres en rouge = trop d'invités à cette table.",
                            "Seats left in red = too many guests at that table."),
        f=font(9, italic=True, color=C_MUTED))
    ws.freeze_panes = f"A{T0}"
    fit_width(ws)


def build_checklist(ws, example):
    setup(ws, C_CORAL, {"A": 16, "B": 46, "C": 15, "D": 11, "E": 13, "F": 6, "G": 26})
    title(ws, "A1", S_CHK, T("Les dates se calculent à partir de la date du mariage (onglet Tableau de bord). "
                             f"Cochez {CHECK} ce qui est fait.",
                             "Dates are worked out from the wedding date (Dashboard tab). "
                             f"{US_UK('Check', 'Tick')} {CHECK} what's done."), "A2")
    header_row(ws, K0 - 1, 1, T(["Quand", "Tâche", "Catégorie", "Semaines avant", "À faire avant le", CHECK,
                                 "Notes"],
                                ["When", "Task", "Category", "Weeks before", "Due by", CHECK, "Notes"]), height=30)
    for i, r in enumerate(range(K0, K1 + 1)):
        weeks, task, cat = TASKS[i] if i < len(TASKS) else (None, None, None)
        when = T(f'=IF(D{r}="","",IF(D{r}<0,-D{r}&" sem. après",IF(D{r}=0,"Jour J",'
                 f'IF(D{r}>=8,ROUND(D{r}/4.345,0)&" mois avant",D{r}&" sem. avant"))))',
                 f'=IF(D{r}="","",IF(D{r}<0,-D{r}&IF(D{r}=-1," week after"," weeks after"),'
                 f'IF(D{r}=0,"Wedding day",IF(D{r}>=8,ROUND(D{r}/4.345,0)&" months before",'
                 f'D{r}&IF(D{r}=1," week before"," weeks before")))))')
        put(ws, f"A{r}", when, bg=C_CALC, border=BOX, f=font(9, color=C_MUTED))
        put(ws, f"B{r}", task, bg=C_INPUT, border=BOX)
        put(ws, f"C{r}", cat, bg=C_INPUT, border=BOX, f=font(9))
        put(ws, f"D{r}", weeks, bg=C_INPUT, border=BOX, align=CENTER)
        put(ws, f"E{r}", f'=IF(OR(D{r}="",{DATE_REF}=""),"",{DATE_REF}-7*D{r})', bg=C_CALC, border=BOX, fmt=DATE,
            align=CENTER)
        done = CHECK if (example and weeks is not None and weeks >= 28 and weeks != 32) else None
        put(ws, f"F{r}", done, bg=C_INPUT, border=BOX, align=CENTER, f=font(12, True, C_GREEN))
        put(ws, f"G{r}", None, bg=C_INPUT, border=BOX, f=font(9, italic=True, color=C_MUTED))
        # H (caché) : clé de tri des tâches à faire, pour le tableau de bord
        ws[f"H{r}"] = f'=IF(OR(B{r}="",F{r}<>""),"",IF(E{r}="",99999,E{r})+ROW()/100000)'
    ws.column_dimensions["H"].hidden = True
    check_column(ws, f"F{K0}:F{K1}", f"A{K0}:E{K1}", K0)
    ws.conditional_formatting.add(f"E{K0}:E{K1}", FormulaRule(formula=[f'AND(E{K0}<>"",F{K0}="",E{K0}<TODAY())'],
                                                              font=Font(name=FONT, bold=True, color=C_CORAL)))
    dv = DataValidation(type="whole", operator="between", formula1="-52", formula2="104", allow_blank=True,
                        showErrorMessage=True,
                        error=T("Nombre de semaines avant le mariage (négatif = après).",
                                "Number of weeks before the wedding (negative = after)."))
    dv.add(f"D{K0}:D{K1}")
    ws.add_data_validation(dv)
    put(ws, f"A{K1 + 2}", T("Date en rouge = en retard. Semaines avant : 0 = le jour J, -2 = deux semaines après.",
                            "Date in red = overdue. Weeks before: 0 = wedding day, -2 = two weeks after."),
        f=font(9, italic=True, color=C_MUTED))
    ws.freeze_panes = f"A{K0}"
    fit_width(ws)


GUIDE_STEPS = T([
    ("Tableau de bord", "Écrivez vos prénoms, la date du mariage et votre budget total. Le tableau de bord "
                        "affiche le compte à rebours, le budget, les réponses des invités et les prochaines tâches."),
    ("Budget", "Pour chaque poste : le budget prévu, puis le coût final quand le devis est signé, et ce que vous "
               "avez déjà payé. Le reste à payer se calcule tout seul."),
    ("Invités", "Une ligne par foyer, avec le nombre de personnes. Notez l'envoi du faire-part, la réponse, "
                "le menu et la table."),
    ("Plan de table", "Donnez un nom et un nombre de places à chaque table : vous voyez tout de suite les places "
                      "libres et les tables trop pleines."),
    ("Rétroplanning", f"40 tâches sont déjà prêtes, de 12 mois avant jusqu'après le mariage. Les dates se "
                      f"calculent toutes seules : cochez {CHECK} au fur et à mesure."),
], [
    ("Dashboard", "Enter your names, the wedding date and your total budget. The dashboard shows the countdown, "
                  "your budget, guest replies and your next tasks."),
    ("Budget", "For each item: the planned budget, then the final cost once booked, and what you have already "
               "paid. What's left to pay is calculated for you."),
    ("Guests", "One row per household, with the number of people. Track invitations, replies, meals and tables."),
    ("Seating plan", "Give each table a name and a number of seats: you instantly see free seats and tables "
                     "that are too full."),
    ("Checklist", f"40 tasks are ready to go, from 12 months before to after the wedding. Dates are calculated "
                  f"for you: {US_UK('check', 'tick')} them off {CHECK} as you go."),
])
GUIDE_TIPS = T([
    "Un invité sans réponse est compté « en attente ». Une ligne sans nombre de personnes compte pour 1.",
    "Ajoutez vos propres tâches à la fin du rétroplanning : indiquez le nombre de semaines avant le mariage, "
    "la date se calcule toute seule.",
    "Les dates en rouge sont en retard : elles apparaissent aussi dans « Prochaines tâches ».",
    "Le tableau de bord est protégé (sauf les cases jaunes). Pour le modifier : menu Révision > "
    "Ôter la protection de la feuille (pas de mot de passe).",
    "Fonctionne avec Excel, LibreOffice et Google Sheets : partagez le fichier pour l'organiser à deux.",
], [
    "A guest with no reply counts as “pending”. A row with no number of people counts as 1.",
    "Add your own tasks at the end of the checklist: enter the number of weeks before the wedding and the date "
    "is calculated for you.",
    "Dates in red are overdue: they also show up in “Next tasks”.",
    "The dashboard is protected (except the yellow cells). To edit it: Review > Unprotect Sheet (no password).",
    "Works with Excel, LibreOffice and Google Sheets: share the file and plan together.",
])


if __name__ == "__main__":
    for example in (False, True):
        wb = build(example)
        path = OUT / file_name("Organisation_mariage", "Wedding_Planner", example)
        wb.save(path)
        print("écrit :", path)
