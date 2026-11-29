#!/usr/bin/env python3
"""Génère le planificateur de budget : une version vierge (à vendre)
et une version remplie d'exemples (offerte en bonus, et pour les photos).

Usage : python3 build_budget.py [année]      (par défaut 2027)
Anglais : BOUTIQUE_LANG=en BOUTIQUE_CUR=USD python3 build_budget.py   (ou GBP)
"""
import random
import sys
import datetime as dt
from pathlib import Path

from openpyxl.formatting.rule import CellIsRule, DataBarRule
from openpyxl.chart import BarChart, LineChart, Reference

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from commun import *  # noqa: E402,F403  (couleurs, formats, T, put, tile, build_guide…)

YEAR = int(sys.argv[1]) if len(sys.argv) > 1 else 2027
OUT = out_dir(Path(__file__).parent)
NAME = T(f"Planificateur de budget {YEAR}", f"Budget Planner {YEAR}")

TOP = Border(top=Side(style="medium", color=C_DARK))

# Noms des onglets, et façon de les citer dans les formules
S_GUIDE = T("Mode d'emploi", "How to use")
S_PAR = T("Paramètres", "Settings")
S_TRA = "Transactions"
S_MOI = T("Mois", "Month")
S_ANN = T("Année", "Year")
S_LIS = T("Listes", "Lists")
PAR = f"'{S_PAR}'"

# Catégories : nom français -> nom anglais
CAT_EN = {
    "Salaire": "Salary", "Prime / 13e mois": "Bonus", "Aides (CAF…)": "Benefits",
    "Revenus complémentaires": "Side income", "Remboursements": "Refunds", "Autres revenus": "Other income",
    "Loyer / crédit immobilier": "Rent / mortgage", "Charges": "Home fees", "Électricité / gaz": "Electricity / gas",
    "Eau": "Water", "Internet / téléphone": "Internet / phone", "Assurances": "Insurance",
    "Courses alimentaires": "Groceries", "Restaurants / livraisons": "Eating out / delivery",
    "Carburant / transports": "Fuel / transport", "Entretien voiture": "Car maintenance",
    "Santé / pharmacie": "Health / pharmacy", "Abonnements": "Subscriptions", "Sport / loisirs": "Sport / leisure",
    "Vêtements": "Clothing", "Beauté / coiffeur": "Beauty / hair", "Maison / déco": "Home / decor",
    "Enfants": "Kids", "Animaux": "Pets", "Cadeaux": "Gifts", "Vacances": "Travel", "Impôts": "Taxes",
    "Crédit conso": "Loan repayments", "Épargne": "Savings", "Divers": "Miscellaneous",
}


def CAT(fr):
    return T(fr, CAT_EN[fr])


# Catégories proposées, avec le budget mensuel utilisé dans la version exemple
REVENUS = [(CAT("Salaire"), 2150), (CAT("Prime / 13e mois"), 0), (CAT("Aides (CAF…)"), 110),
           (CAT("Revenus complémentaires"), 0), (CAT("Remboursements"), 0), (CAT("Autres revenus"), 0)]
DEPENSES = [(CAT("Loyer / crédit immobilier"), 720), (CAT("Charges"), 40), (CAT("Électricité / gaz"), 85),
            (CAT("Eau"), 30), (CAT("Internet / téléphone"), 45), (CAT("Assurances"), 65),
            (CAT("Courses alimentaires"), 380), (CAT("Restaurants / livraisons"), 80),
            (CAT("Carburant / transports"), 140), (CAT("Entretien voiture"), 30),
            (CAT("Santé / pharmacie"), 25), (CAT("Abonnements"), 30), (CAT("Sport / loisirs"), 60),
            (CAT("Vêtements"), 50), (CAT("Beauté / coiffeur"), 25), (CAT("Maison / déco"), 30),
            (CAT("Enfants"), 0), (CAT("Animaux"), 0), (CAT("Cadeaux"), 30), (CAT("Vacances"), 80),
            (CAT("Impôts"), 0), (CAT("Crédit conso"), 0), (CAT("Épargne"), 200), (CAT("Divers"), 40)]

# Emplacements dans l'onglet Paramètres
P_REV = list(range(8, 18))     # 10 lignes de revenus
P_DEP = list(range(21, 51))    # 30 lignes de dépenses
REV_RANGE = f"{PAR}!$A$8:$A$17"
DEP_RANGE = f"{PAR}!$A$21:$A$50"
YEAR_REF = f"{PAR}!$B$3"
SOLDE_REF = f"{PAR}!$B$4"

# Onglet Transactions
T_FIRST, T_LAST = 5, 2004
L_REVENU, L_DEPENSE, L_INCONNUE = T("Revenu", "Income"), T("Dépense", "Expense"), T("Catégorie inconnue",
                                                                                     "Unknown category")


def trng(col):
    return f"{S_TRA}!${col}${T_FIRST}:${col}${T_LAST}"


def sumifs_month(cat_cell, month_expr):
    return (f'SUMIFS({trng("D")},{trng("C")},{cat_cell},'
            f'{trng("A")},">="&DATE({YEAR_REF},{month_expr},1),'
            f'{trng("A")},"<"&DATE({YEAR_REF},{month_expr}+1,1))')


# ---------- Données d'exemple ----------
def example_transactions(year):
    rnd = random.Random(42)
    rows = []

    def add(m, d, desc, cat, amount):
        rows.append((dt.date(year, m, d), desc, cat, round(amount, 2)))

    for m in range(1, 13):
        add(m, 28, T("Salaire", "Salary"), CAT("Salaire"), 2150)
        add(m, 5, T("Aide au logement", "Housing benefit"), CAT("Aides (CAF…)"), 110)
        add(m, 3, T("Loyer", "Rent"), CAT("Loyer / crédit immobilier"), 720)
        add(m, 3, T("Charges de l'immeuble", "Building fees"), CAT("Charges"), 40)
        add(m, 10, T("Électricité", "Electricity"), CAT("Électricité / gaz"), 85)
        add(m, 12, T("Eau", "Water bill"), CAT("Eau"), 29.5)
        add(m, 8, T("Box internet + forfait mobile", "Internet + phone plan"), CAT("Internet / téléphone"), 44.99)
        add(m, 6, T("Assurance habitation + auto", "Home + car insurance"), CAT("Assurances"), 64.5)
        add(m, 15, T("Streaming vidéo", "Video streaming"), CAT("Abonnements"), 13.49)
        add(m, 15, T("Musique en ligne", "Music streaming"), CAT("Abonnements"), 10.99)
        add(m, 2, T("Salle de sport", "Gym"), CAT("Sport / loisirs"), 29.9)
        add(m, 27, T("Virement vers le livret", "Transfer to savings"), CAT("Épargne"), 200)
        for _ in range(5):
            add(m, rnd.randint(1, 28), rnd.choice([T("Supermarché", "Supermarket"), T("Marché", US_UK("Farmers market", "Market")),
                                                   T("Primeur", "Greengrocer"), T("Supermarché", "Supermarket")]),
                CAT("Courses alimentaires"), rnd.uniform(38, 105))
        for _ in range(rnd.randint(1, 3)):
            add(m, rnd.randint(1, 28), rnd.choice([T("Restaurant", "Restaurant"),
                                                   T("Livraison repas", "Food delivery"),
                                                   T("Café entre amis", "Coffee with friends")]),
                CAT("Restaurants / livraisons"), rnd.uniform(12, 48))
        for _ in range(3):
            add(m, rnd.randint(1, 28), T("Plein d'essence", US_UK("Gas", "Petrol")), CAT("Carburant / transports"),
                rnd.uniform(42, 62))
        if rnd.random() < 0.7:
            add(m, rnd.randint(1, 28), T("Pharmacie", "Pharmacy"), CAT("Santé / pharmacie"), rnd.uniform(8, 32))
            add(m, rnd.randint(1, 28), T("Remboursement Sécu", "Health insurance refund"), CAT("Remboursements"),
                rnd.uniform(15, 25))
        if rnd.random() < 0.6:
            add(m, rnd.randint(1, 28), rnd.choice([T("Cinéma", US_UK("Movies", "Cinema")), T("Sortie", "Night out"),
                                                   T("Concert", "Concert")]),
                CAT("Sport / loisirs"), rnd.uniform(12, 40))
        if rnd.random() < 0.5:
            add(m, rnd.randint(1, 28), T("Vêtements", "Clothes"), CAT("Vêtements"), rnd.uniform(25, 90))
        if m % 2 == 0:
            add(m, rnd.randint(1, 28), T("Coiffeur", "Haircut"), CAT("Beauté / coiffeur"), 28)
        if rnd.random() < 0.4:
            add(m, rnd.randint(1, 28), T("Petit équipement maison", "Home supplies"), CAT("Maison / déco"),
                rnd.uniform(15, 60))
        for _ in range(rnd.randint(1, 2)):
            add(m, rnd.randint(1, 28), T("Dépense imprévue", "Unexpected expense"), CAT("Divers"),
                rnd.uniform(8, 35))
        if rnd.random() < 0.3:
            add(m, rnd.randint(1, 28), T("Cadeau d'anniversaire", "Birthday gift"), CAT("Cadeaux"),
                rnd.uniform(20, 45))
    add(4, 18, T("Révision voiture", "Car service"), CAT("Entretien voiture"), 185)
    add(10, 9, T("Pneus", US_UK("Tires", "Tyres")), CAT("Entretien voiture"), 140)
    add(7, 20, T("Acompte location vacances", US_UK("Vacation rental deposit", "Holiday let deposit")), CAT("Vacances"), 250)
    add(8, 4, T("Vacances", US_UK("Summer vacation", "Summer holiday")), CAT("Vacances"), 640)
    add(12, 15, T("Prime de fin d'année", "Year-end bonus"), CAT("Prime / 13e mois"), 1200)
    add(12, 18, T("Cadeaux de Noël", "Christmas gifts"), CAT("Cadeaux"), 260)
    add(6, 14, T("Vente d'objets d'occasion", "Sold used items"), CAT("Revenus complémentaires"), 85)
    rows.sort(key=lambda r: r[0])
    return rows


# ---------- Construction du classeur ----------
def build(example: bool) -> Workbook:
    wb = new_workbook(NAME)

    guide = wb.active
    guide.title = S_GUIDE
    par = wb.create_sheet(S_PAR)
    tra = wb.create_sheet(S_TRA)
    moi = wb.create_sheet(S_MOI)
    ann = wb.create_sheet(S_ANN)
    lis = wb.create_sheet(S_LIS)

    for ws, color in [(guide, C_DARK), (par, C_MUTED), (tra, C_CORAL), (moi, C_GREEN),
                      (ann, C_DARK), (lis, C_MUTED)]:
        ws.sheet_view.showGridLines = False
        ws.sheet_properties.tabColor = color

    build_listes(lis)
    build_parametres(par, example)
    build_transactions(tra, example)
    build_mois(moi)
    build_annee(ann)
    build_guide(guide, NAME, GUIDE_SUBTITLE, GUIDE_STEPS, GUIDE_TIPS)
    for ws in (par, tra):
        fit_width(ws)
    lis.sheet_state = "hidden"
    wb.active = 0
    return wb


def build_listes(ws):
    put(ws, "A1", T("Catégories (calcul)", "Categories (calculation)"), f=font(bold=True))
    for i in range(1, 41):
        r = i + 1
        ws[f"A{r}"] = (f'=IF({i}<=$C$2,INDEX({REV_RANGE},{i}),'
                       f'IF({i}-$C$2<=$C$3,INDEX({DEP_RANGE},{i}-$C$2),""))')
    put(ws, "C1", T("Nb revenus / dépenses", "Nb income / expenses"), f=font(bold=True))
    ws["C2"] = f"=COUNTA({REV_RANGE})"
    ws["C3"] = f"=COUNTA({DEP_RANGE})"
    put(ws, "D1", T("Mois", "Months"), f=font(bold=True))
    for i, m in enumerate(MONTHS):
        ws[f"D{i + 2}"] = m
    put(ws, "E1", T("Mois choisi", "Chosen month"), f=font(bold=True))
    ws["E2"] = f"=IFERROR(MATCH({S_MOI}!$B$3,$D$2:$D$13,0),1)"
    put(ws, "F1", T("Mois avec des saisies", "Months with entries"), f=font(bold=True))
    ws["F2"] = f"=MAX(1,SUMPRODUCT(--(({S_ANN}!$B$36:$M$36+{S_ANN}!$B$69:$M$69)>0)))"


def build_parametres(ws, example):
    ws.column_dimensions["A"].width = 32
    ws.column_dimensions["B"].width = 22
    ws.column_dimensions["C"].width = 4
    ws.column_dimensions["D"].width = 30
    ws.column_dimensions["E"].width = 16

    put(ws, "A1", S_PAR, f=font(18, True, C_DARK))
    ws.row_dimensions[1].height = 30

    put(ws, "A3", T("Année du budget", "Budget year"), f=font(bold=True))
    put(ws, "B3", YEAR, bg=C_INPUT, border=BOX, align=CENTER, f=font(11, True))
    put(ws, "D3", T("Changez l'année : tout le classeur suit.", "Change the year: the whole file follows."),
        f=font(9, italic=True, color=C_MUTED))
    put(ws, "A4", T("Solde de départ sur le compte", "Starting account balance"), f=font(bold=True))
    put(ws, "B4", 1250 if example else 0, bg=C_INPUT, border=BOX, fmt=EUR, align=RIGHT)
    put(ws, "D4", T("L'argent sur votre compte au 1er janvier.", "The money in your account on January 1st."),
        f=font(9, italic=True, color=C_MUTED))

    def section(row, title, color, light, items, rows):
        ws.merge_cells(f"A{row - 2}:B{row - 2}")
        put(ws, f"A{row - 2}", title, f=font(12, True, color))
        put(ws, f"A{row - 1}", T("Catégorie", "Category"), f=font(bold=True, color=C_WHITE), bg=color, border=BOX)
        put(ws, f"B{row - 1}", T("Budget prévu par mois", "Monthly budget"), f=font(bold=True, color=C_WHITE),
            bg=color, border=BOX, align=CENTER)
        for i, r in enumerate(rows):
            name, budget = items[i] if i < len(items) else (None, None)
            put(ws, f"A{r}", name, bg=C_INPUT, border=BOX)
            put(ws, f"B{r}", budget if (example and budget) else None,
                bg=C_INPUT, border=BOX, fmt=EUR, align=RIGHT)

    section(P_REV[0], T("Mes revenus", "My income"), C_GREEN, C_GREEN_L, REVENUS, P_REV)
    section(P_DEP[0], T("Mes dépenses", "My expenses"), C_CORAL, C_CORAL_L, DEPENSES, P_DEP)

    # Résumé du budget prévu
    ws.merge_cells("D7:E7")
    put(ws, "D7", T("Résumé de mon budget prévu", "My planned budget"), f=font(bold=True, color=C_WHITE),
        bg=C_DARK, align=CENTER)
    lines = [(T("Revenus prévus / mois", "Planned income / month"), f"=SUM(B{P_REV[0]}:B{P_REV[-1]})", C_GREEN),
             (T("Dépenses prévues / mois", "Planned expenses / month"), f"=SUM(B{P_DEP[0]}:B{P_DEP[-1]})", C_CORAL),
             (T("Reste prévu / mois", "Left over / month"), "=E8-E9", C_DARK)]
    for i, (label, formula, color) in enumerate(lines):
        r = 8 + i
        put(ws, f"D{r}", label, bg=C_CALC, border=BOX)
        put(ws, f"E{r}", formula, bg=C_CALC, border=BOX, fmt=EUR, align=RIGHT, f=font(bold=True, color=color))
    ws.conditional_formatting.add("E10", CellIsRule(operator="lessThan", formula=["0"],
                                                    font=Font(name=FONT, bold=True, color=C_CORAL)))

    notes = T(["Astuces :",
               "• Renommez, ajoutez ou effacez des catégories librement.",
               "• Pas de ligne vide au milieu d'une liste.",
               "• Chaque catégorie doit avoir un nom unique.",
               "• Laissez le budget vide si vous ne voulez pas en fixer."],
              ["Tips:",
               "• Rename, add or delete categories freely.",
               "• No empty row in the middle of a list.",
               "• Each category needs a unique name.",
               "• Leave the budget empty if you don't want one."])
    for i, n in enumerate(notes):
        put(ws, f"D{12 + i}", n, f=font(9, i == 0, C_MUTED, italic=i > 0))
    ws.freeze_panes = "A6"


def build_transactions(ws, example):
    widths = {"A": 13, "B": 40, "C": 28, "D": 14, "E": 13}
    for col, w in widths.items():
        ws.column_dimensions[col].width = w
    put(ws, "A1", "Transactions", f=font(18, True, C_DARK))
    ws.row_dimensions[1].height = 30
    put(ws, "A2", T("Une ligne par dépense ou revenu. Le montant est toujours positif : "
                    "c'est la catégorie qui indique s'il s'agit d'un revenu ou d'une dépense.",
                    "One row per expense or income. The amount is always positive: "
                    "the category tells whether it is income or an expense."),
        f=font(9, italic=True, color=C_MUTED))

    headers = T(["Date", "Description", "Catégorie", "Montant", "Type"],
                ["Date", "Description", "Category", "Amount", "Type"])
    for i, h in enumerate(headers):
        col = "ABCDE"[i]
        put(ws, f"{col}4", h, f=font(bold=True, color=C_WHITE), bg=C_DARK, border=BOX,
            align=CENTER if i != 1 else LEFT)
    ws.row_dimensions[4].height = 22

    if example:
        data = example_transactions(YEAR)
    else:
        data = [(dt.date(YEAR, 1, 3), T("Exemple : courses de la semaine (ligne à effacer)",
                                        "Example: weekly groceries (delete this row)"),
                 CAT("Courses alimentaires"), 85.40)]

    for r in range(T_FIRST, T_LAST + 1):
        row = data[r - T_FIRST] if r - T_FIRST < len(data) else (None, None, None, None)
        put(ws, f"A{r}", row[0], bg=C_INPUT, border=BOX, fmt=DATE, align=CENTER)
        put(ws, f"B{r}", row[1], bg=C_INPUT, border=BOX)
        put(ws, f"C{r}", row[2], bg=C_INPUT, border=BOX)
        put(ws, f"D{r}", row[3], bg=C_INPUT, border=BOX, fmt=EUR, align=RIGHT)
        put(ws, f"E{r}",
            f'=IF(C{r}="","",IF(COUNTIF({REV_RANGE},C{r})>0,"{L_REVENU}",'
            f'IF(COUNTIF({DEP_RANGE},C{r})>0,"{L_DEPENSE}","{L_INCONNUE}")))',
            bg=C_CALC, border=BOX, align=CENTER, f=font(9, color=C_MUTED))

    rng = f"E{T_FIRST}:E{T_LAST}"
    ws.conditional_formatting.add(rng, CellIsRule(operator="equal", formula=[f'"{L_REVENU}"'],
                                                  font=Font(name=FONT, size=9, bold=True, color=C_GREEN)))
    ws.conditional_formatting.add(rng, CellIsRule(operator="equal", formula=[f'"{L_DEPENSE}"'],
                                                  font=Font(name=FONT, size=9, bold=True, color=C_CORAL)))
    ws.conditional_formatting.add(rng, CellIsRule(operator="equal", formula=[f'"{L_INCONNUE}"'],
                                                  font=Font(name=FONT, size=9, bold=True, color="B91C1C")))

    dv_cat = DataValidation(type="list", formula1=f"{S_LIS}!$A$2:$A$41", allow_blank=True,
                            showErrorMessage=True, errorTitle=T("Catégorie", "Category"),
                            error=T("Choisissez une catégorie dans la liste. "
                                    "Vous pouvez en ajouter dans l'onglet Paramètres.",
                                    "Pick a category from the list. You can add more in the Settings tab."))
    dv_cat.add(f"C{T_FIRST}:C{T_LAST}")
    dv_amt = DataValidation(type="decimal", operator="greaterThanOrEqual", formula1="0",
                            allow_blank=True, showErrorMessage=True, errorTitle=T("Montant", "Amount"),
                            error=T("Indiquez un montant positif (sans le signe moins).",
                                    "Enter a positive amount (no minus sign)."))
    dv_amt.add(f"D{T_FIRST}:D{T_LAST}")
    dv_date = DataValidation(type="date", operator="greaterThan", formula1="1",
                             allow_blank=True, showErrorMessage=True, errorTitle="Date",
                             error=T("Indiquez une date, par exemple 03/01/" + str(YEAR) + ".",
                                     "Enter a date."))
    dv_date.add(f"A{T_FIRST}:A{T_LAST}")
    for dv in (dv_cat, dv_amt, dv_date):
        ws.add_data_validation(dv)

    ws.auto_filter.ref = f"A4:E{T_LAST}"
    ws.freeze_panes = "A5"


def build_mois(ws):
    for col, w in {"A": 30, "B": 15, "C": 15, "D": 18, "E": 13}.items():
        ws.column_dimensions[col].width = w
    ws.merge_cells("A1:E1")
    put(ws, "A1", T(f'="Mon budget de "&LOWER(B3)&" "&{YEAR_REF}', f'="My budget for "&B3&" "&{YEAR_REF}'),
        f=font(18, True, C_DARK))
    ws.row_dimensions[1].height = 30

    put(ws, "A3", T("Choisissez le mois  ▸", "Pick a month  ▸"), f=font(11, True), align=RIGHT)
    ws.merge_cells("B3:C3")
    put(ws, "B3", MONTHS[0], f=font(12, True, C_DARK), bg=C_INPUT, align=CENTER, border=BOX)
    ws["C3"].border = BOX
    ws["B3"].protection = Protection(locked=False)
    dv = DataValidation(type="list", formula1=f"{S_LIS}!$D$2:$D$13", allow_blank=False,
                        showErrorMessage=True, error=T("Choisissez un mois dans la liste.",
                                                       "Pick a month from the list."))
    dv.add("B3")
    ws.add_data_validation(dv)
    ws.row_dimensions[3].height = 24

    M = f"{S_LIS}!$E$2"
    r0, r1 = 9, 18     # revenus
    d0, d1 = 22, 51    # dépenses
    tot_r, tot_d = r1 + 1, d1 + 1

    tile(ws, "A5", "A6", T("REVENUS DU MOIS", "INCOME THIS MONTH"), f"=C{tot_r}", C_GREEN, C_GREEN_L)
    tile(ws, "B5", "B6", T("DÉPENSES DU MOIS", "SPENT THIS MONTH"), f"=C{tot_d}", C_CORAL, C_CORAL_L,
         merge=("B5:C5", "B6:C6"))
    tile(ws, "D5", "D6", T("IL ME RESTE", "LEFT OVER"), f"=C{tot_r}-C{tot_d}", C_DARK, C_LIGHT,
         merge=("D5:E5", "D6:E6"))
    ws.row_dimensions[5].height = 18
    ws.row_dimensions[6].height = 34

    def header(row, cols, color):
        for i, h in enumerate(cols):
            col = "ABCDE"[i]
            put(ws, f"{col}{row}", h, f=font(bold=True, color=C_WHITE), bg=color, border=BOX,
                align=LEFT if i == 0 else CENTER)
        ws.row_dimensions[row].height = 20

    header(r0 - 1, T(["REVENUS", "Prévu", "Réel", "Écart"], ["INCOME", "Planned", "Actual", "Difference"]), C_GREEN)
    for i, r in enumerate(range(r0, r1 + 1)):
        p = P_REV[i]
        put(ws, f"A{r}", f"=IF({PAR}!A{p}=\"\",\"\",{PAR}!A{p})", bg=C_CALC, border=BOX)
        put(ws, f"B{r}", f"=IF(A{r}=\"\",\"\",{PAR}!B{p})", bg=C_CALC, border=BOX, fmt=EUR)
        put(ws, f"C{r}", f'=IF(A{r}="","",{sumifs_month(f"A{r}", M)})', bg=C_CALC, border=BOX,
            fmt=EUR, f=font(bold=True))
        put(ws, f"D{r}", f'=IF(A{r}="","",C{r}-B{r})', bg=C_CALC, border=BOX, fmt=EUR)
    put(ws, f"A{tot_r}", T("Total revenus", "Total income"), f=font(bold=True), bg=C_GREEN_L, border=BOX)
    for col in "BC":
        put(ws, f"{col}{tot_r}", f"=SUM({col}{r0}:{col}{r1})", f=font(bold=True), bg=C_GREEN_L,
            border=BOX, fmt=EUR)
    put(ws, f"D{tot_r}", f"=C{tot_r}-B{tot_r}", f=font(bold=True), bg=C_GREEN_L, border=BOX, fmt=EUR)

    header(d0 - 1, T(["DÉPENSES", "Prévu", "Réel", "Reste à dépenser", "% utilisé"],
                     ["EXPENSES", "Planned", "Actual", "Left to spend", "% used"]), C_CORAL)
    for i, r in enumerate(range(d0, d1 + 1)):
        p = P_DEP[i]
        put(ws, f"A{r}", f"=IF({PAR}!A{p}=\"\",\"\",{PAR}!A{p})", bg=C_CALC, border=BOX)
        put(ws, f"B{r}", f"=IF(A{r}=\"\",\"\",{PAR}!B{p})", bg=C_CALC, border=BOX, fmt=EUR)
        put(ws, f"C{r}", f'=IF(A{r}="","",{sumifs_month(f"A{r}", M)})', bg=C_CALC, border=BOX,
            fmt=EUR, f=font(bold=True))
        put(ws, f"D{r}", f'=IF(A{r}="","",B{r}-C{r})', bg=C_CALC, border=BOX, fmt=EUR)
        put(ws, f"E{r}", f'=IF(A{r}="","",IF(B{r}=0,"",C{r}/B{r}))', bg=C_CALC, border=BOX,
            fmt=PCT, align=CENTER)
    put(ws, f"A{tot_d}", T("Total dépenses", "Total expenses"), f=font(bold=True), bg=C_CORAL_L, border=BOX)
    for col in "BC":
        put(ws, f"{col}{tot_d}", f"=SUM({col}{d0}:{col}{d1})", f=font(bold=True), bg=C_CORAL_L,
            border=BOX, fmt=EUR)
    put(ws, f"D{tot_d}", f"=B{tot_d}-C{tot_d}", f=font(bold=True), bg=C_CORAL_L, border=BOX, fmt=EUR)
    put(ws, f"E{tot_d}", f'=IF(B{tot_d}=0,"",C{tot_d}/B{tot_d})', f=font(bold=True), bg=C_CORAL_L,
        border=BOX, fmt=PCT, align=CENTER)

    red = Font(name=FONT, bold=True, color=C_CORAL)
    ws.conditional_formatting.add(f"D{d0}:D{tot_d}", CellIsRule(operator="lessThan", formula=["0"], font=red))
    ws.conditional_formatting.add(f"E{d0}:E{tot_d}", CellIsRule(operator="greaterThan", formula=["1"], font=red))
    ws.conditional_formatting.add(f"E{d0}:E{d1}", DataBarRule(start_type="num", start_value=0, end_type="num",
                                                             end_value=1, color="8FB8C2"))
    ws.conditional_formatting.add("D6", CellIsRule(operator="lessThan", formula=["0"],
                                                   font=Font(name=FONT, size=16, bold=True, color=C_CORAL)))
    ws.freeze_panes = "A8"
    ws.protection.sheet = True
    ws.page_setup.orientation = "portrait"
    ws.page_setup.fitToWidth = 1
    ws.page_setup.fitToHeight = 0
    ws.sheet_properties.pageSetUpPr.fitToPage = True


def build_annee(ws):
    ws.column_dimensions["A"].width = 28
    for i in range(12):
        ws.column_dimensions["BCDEFGHIJKLM"[i]].width = 11
    ws.column_dimensions["N"].width = 13
    ws.column_dimensions["O"].width = 13

    put(ws, "A1", T(f'="Bilan de l\'année "&{YEAR_REF}', f'="Annual summary "&{YEAR_REF}'),
        f=font(18, True, C_DARK))
    ws.row_dimensions[1].height = 30

    HDR, R0, R1, RT = 24, 26, 35, 36
    D0, D1, DT = 39, 68, 69
    REST, SOLDE = 71, 72

    tile(ws, "B3", "B4", T("REVENUS DE L'ANNÉE", "INCOME THIS YEAR"), f"=N{RT}", C_GREEN, C_GREEN_L,
         merge=("B3:D3", "B4:D4"))
    tile(ws, "E3", "E4", T("DÉPENSES DE L'ANNÉE", "SPENT THIS YEAR"), f"=N{DT}", C_CORAL, C_CORAL_L,
         merge=("E3:G3", "E4:G4"))
    tile(ws, "H3", "H4", T("RESTE SUR L'ANNÉE", "LEFT OVER THIS YEAR"), f"=N{REST}", C_DARK, C_LIGHT,
         merge=("H3:J3", "H4:J4"))
    tile(ws, "K3", "K4", T("SOLDE EN FIN D'ANNÉE", "YEAR-END BALANCE"), f"=M{SOLDE}", C_DARK, C_LIGHT,
         merge=("K3:M3", "K4:M4"))
    ws.row_dimensions[3].height = 18
    ws.row_dimensions[4].height = 34

    # En-têtes du tableau
    put(ws, f"A{HDR - 1}", T("Détail mois par mois", "Month by month"), f=font(12, True, C_DARK))
    cols = [T("Catégorie", "Category")] + MONTHS_SHORT + ["Total", T("Moyenne / mois", "Monthly average")]
    for i, h in enumerate(cols):
        col = ws.cell(row=HDR, column=i + 1)
        put(ws, col.coordinate, h, f=font(9 if i == 14 else 10, True, C_WHITE), bg=C_DARK, border=BOX,
            align=LEFT if i == 0 else CENTER)
    ws.row_dimensions[HDR].height = 22

    def section_label(row, text, color, light):
        for c in range(1, 16):
            ws.cell(row=row, column=c).fill = fill(light)
        put(ws, f"A{row}", text, f=font(10, True, color), bg=light)

    def cat_rows(rows, prows):
        for i, r in enumerate(rows):
            p = prows[i]
            put(ws, f"A{r}", f"=IF({PAR}!A{p}=\"\",\"\",{PAR}!A{p})", border=BOX)
            for m in range(1, 13):
                c = ws.cell(row=r, column=m + 1)
                put(ws, c.coordinate, f'=IF($A{r}="","",{sumifs_month(f"$A{r}", m)})', border=BOX, fmt=EUR0)
            put(ws, f"N{r}", f'=IF($A{r}="","",SUM(B{r}:M{r}))', border=BOX, fmt=EUR0, f=font(bold=True))
            put(ws, f"O{r}", f'=IF($A{r}="","",N{r}/{S_LIS}!$F$2)', border=BOX, fmt=EUR0, f=font(color=C_MUTED))

    def total_row(row, first, last, label, color, light):
        put(ws, f"A{row}", label, f=font(bold=True, color=color), bg=light, border=BOX)
        for c in range(2, 15):
            cell = ws.cell(row=row, column=c)
            L = cell.column_letter
            put(ws, cell.coordinate, f"=SUM({L}{first}:{L}{last})", f=font(bold=True, color=color),
                bg=light, border=BOX, fmt=EUR0)
        put(ws, f"O{row}", f"=N{row}/{S_LIS}!$F$2", f=font(bold=True, color=color), bg=light, border=BOX,
            fmt=EUR0)

    section_label(R0 - 1, T("REVENUS", "INCOME"), C_GREEN, C_GREEN_L)
    cat_rows(range(R0, R1 + 1), P_REV)
    total_row(RT, R0, R1, T("Total revenus", "Total income"), C_GREEN, C_GREEN_L)
    section_label(D0 - 1, T("DÉPENSES", "EXPENSES"), C_CORAL, C_CORAL_L)
    cat_rows(range(D0, D1 + 1), P_DEP)
    total_row(DT, D0, D1, T("Total dépenses", "Total expenses"), C_CORAL, C_CORAL_L)

    put(ws, f"A{REST}", T("Reste (revenus – dépenses)", "Left over (income – expenses)"),
        f=font(bold=True, color=C_WHITE), bg=C_DARK, border=BOX)
    put(ws, f"A{SOLDE}", T("Solde du compte en fin de mois", "Account balance at month end"),
        f=font(bold=True, color=C_DARK), bg=C_LIGHT, border=BOX)
    for m in range(1, 13):
        L = "BCDEFGHIJKLM"[m - 1]
        put(ws, f"{L}{REST}", f"={L}{RT}-{L}{DT}", f=font(bold=True, color=C_WHITE), bg=C_DARK, border=BOX, fmt=EUR0)
        prev = SOLDE_REF if m == 1 else f"{'BCDEFGHIJKLM'[m - 2]}{SOLDE}"
        put(ws, f"{L}{SOLDE}", f"={prev}+{L}{REST}", f=font(bold=True, color=C_DARK), bg=C_LIGHT,
            border=BOX, fmt=EUR0)
    put(ws, f"N{REST}", f"=SUM(B{REST}:M{REST})", f=font(bold=True, color=C_WHITE), bg=C_DARK, border=BOX, fmt=EUR0)
    put(ws, f"O{REST}", f"=N{REST}/{S_LIS}!$F$2", f=font(bold=True, color=C_WHITE), bg=C_DARK, border=BOX,
        fmt=EUR0)
    put(ws, f"N{SOLDE}", f"=M{SOLDE}", f=font(bold=True, color=C_DARK), bg=C_LIGHT, border=BOX, fmt=EUR0)
    put(ws, f"O{SOLDE}", None, bg=C_LIGHT, border=BOX)
    ws.conditional_formatting.add(f"B{REST}:O{REST}", CellIsRule(operator="lessThan", formula=["0"],
                                                                fill=fill(C_CORAL)))
    ws.conditional_formatting.add(f"B{SOLDE}:N{SOLDE}", CellIsRule(operator="lessThan", formula=["0"],
                                                                  font=Font(name=FONT, bold=True, color=C_CORAL)))
    put(ws, f"A{SOLDE + 2}", T("La moyenne est calculée sur les mois où vous avez déjà saisi quelque chose.",
                               "The average only counts months where you have entered something."),
        f=font(9, italic=True, color=C_MUTED))

    # Graphique 1 : revenus et dépenses par mois
    ch = BarChart()
    ch.type = "col"
    ch.grouping = "clustered"
    ch.title = T("Revenus et dépenses par mois", "Income and expenses by month")
    ch.add_data(Reference(ws, min_col=1, max_col=13, min_row=RT, max_row=RT), from_rows=True, titles_from_data=True)
    ch.add_data(Reference(ws, min_col=1, max_col=13, min_row=DT, max_row=DT), from_rows=True, titles_from_data=True)
    ch.set_categories(Reference(ws, min_col=2, max_col=13, min_row=HDR, max_row=HDR))
    for s, color in zip(ch.series, [C_GREEN, C_CORAL]):
        s.graphicalProperties.solidFill = color
        s.graphicalProperties.line.solidFill = color
    ch.gapWidth = 60
    ch.y_axis.number_format = AXIS
    ch.legend.position = "b"
    style_chart(ch)
    ch.width, ch.height = 16, 7.6
    ws.add_chart(ch, "A6")

    # Graphique 2 : solde du compte
    lc = LineChart()
    lc.title = T("Évolution du solde du compte", "Account balance over the year")
    lc.add_data(Reference(ws, min_col=1, max_col=13, min_row=SOLDE, max_row=SOLDE), from_rows=True,
                titles_from_data=True)
    lc.set_categories(Reference(ws, min_col=2, max_col=13, min_row=HDR, max_row=HDR))
    s = lc.series[0]
    s.graphicalProperties.line.solidFill = C_DARK
    s.graphicalProperties.line.width = 32000
    s.smooth = False
    lc.y_axis.number_format = AXIS
    style_chart(lc)
    lc.legend = None
    lc.width, lc.height = 16, 7.6
    ws.add_chart(lc, "H6")

    ws.freeze_panes = "B1"
    ws.protection.sheet = True
    ws.page_setup.orientation = "landscape"
    ws.page_setup.fitToWidth = 1
    ws.page_setup.fitToHeight = 0
    ws.sheet_properties.pageSetUpPr.fitToPage = True


GUIDE_SUBTITLE = T("Suivez vos revenus et vos dépenses mois par mois, en quelques minutes par semaine.",
                   "Track your income and spending month by month, in just a few minutes a week.")
GUIDE_STEPS = T([
    ("Paramètres", "Indiquez l'année et l'argent sur votre compte au 1er janvier. Adaptez la liste "
                   "des catégories et notez le budget que vous prévoyez chaque mois pour chacune."),
    ("Transactions", "Notez chaque dépense et chaque revenu : la date, une description, la catégorie "
                     "(à choisir dans la liste) et le montant. Le montant est toujours positif."),
    ("Mois", "Choisissez un mois en haut de la page pour comparer ce que vous aviez prévu et ce que "
             "vous avez vraiment dépensé, catégorie par catégorie."),
    ("Année", "Retrouvez le bilan de l'année, les graphiques et l'évolution du solde de votre compte."),
], [
    ("Settings", "Enter the year and the money in your account on January 1st. Adjust the list of "
                 "categories and set the budget you plan for each one every month."),
    ("Transactions", "Log every expense and every bit of income: the date, a description, the category "
                     "(picked from the list) and the amount. The amount is always positive."),
    ("Month", "Pick a month at the top of the page to compare what you planned with what you actually "
              "spent, category by category."),
    ("Year", "See your whole year at a glance: totals, charts and how your account balance changes."),
])
GUIDE_TIPS = T([
    "Si vous renommez une catégorie, corrigez aussi les anciennes transactions qui portent l'ancien nom.",
    "Une transaction marquée « Catégorie inconnue » n'est comptée nulle part : choisissez une catégorie de la liste.",
    "Les onglets Mois et Année sont protégés pour éviter d'effacer un calcul par erreur. "
    "Pour les modifier : menu Révision > Ôter la protection de la feuille (pas de mot de passe).",
    "Fonctionne avec Excel, LibreOffice et Google Sheets (Fichier > Importer).",
    "Pour l'année suivante : gardez une copie du fichier, videz l'onglet Transactions et changez l'année dans Paramètres.",
], [
    "If you rename a category, also update past transactions that use the old name.",
    "A transaction marked “Unknown category” isn't counted anywhere: pick a category from the list.",
    "The Month and Year tabs are protected so a formula can't be deleted by mistake. "
    "To edit them: Review > Unprotect Sheet (no password).",
    "Works with Excel, LibreOffice and Google Sheets (File > Import).",
    "For next year: keep a copy of the file, clear the Transactions tab and change the year in Settings.",
])


if __name__ == "__main__":
    for example in (False, True):
        wb = build(example)
        path = OUT / file_name(f"Budget_{YEAR}", f"Budget_Planner_{YEAR}", example)
        wb.save(path)
        print("écrit :", path)
