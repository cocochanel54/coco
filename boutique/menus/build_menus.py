#!/usr/bin/env python3
"""Génère le planificateur « Menus de la semaine & liste de courses »
(version vierge à vendre + version remplie, offerte en bonus et pour les photos).

Usage : python3 build_menus.py
Anglais : BOUTIQUE_LANG=en BOUTIQUE_CUR=USD python3 build_menus.py   (mesures américaines : lb, oz, cup)
          BOUTIQUE_LANG=en BOUTIQUE_CUR=GBP python3 build_menus.py   (grammes et millilitres)
"""
import sys
import datetime as dt
from pathlib import Path

from openpyxl.formatting.rule import FormulaRule

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from commun import *  # noqa: E402,F403

OUT = out_dir(Path(__file__).parent)
NAME = T("Menus de la semaine & liste de courses", "Weekly Meal Planner & Grocery List")
US = LANG == "en" and CURRENCY == "USD"     # mesures américaines

S_GUIDE = T("Mode d'emploi", "How to use")
S_SEM = T("Semaine", "Week")
S_LST = T("Liste de courses", US_UK("Grocery list", "Shopping list"))
S_REC = T("Recettes", "Recipes")
S_ING = T("Ingrédients", "Ingredients")
S_LIS = T("Listes", "Lists")

RAYONS = [T("Fruits et légumes", US_UK("Produce", "Fruit & veg")), T("Boucherie et poisson", "Meat & fish"),
          T("Crèmerie", "Dairy & eggs"), T("Boulangerie", "Bakery"),
          T("Épicerie salée", US_UK("Pantry", "Food cupboard")), T("Épicerie sucrée", "Baking & breakfast"),
          T("Surgelés", "Frozen"), T("Boissons", "Drinks"), T("Hygiène et maison", "Household")]
R_FL, R_BP, R_CR, R_BO, R_ES, R_SU, R_SG, R_BS, R_HM = RAYONS

UNIT_FR = ["g", "ml", "pièce", "boîte", "paquet", "tranche", "gousse", "bouteille", "pot", "sachet"]
UNIT_UK = dict(zip(UNIT_FR, ["g", "ml", "each", "tin", "pack", "slice", "clove", "bottle", "jar", "bag"]))
UNIT_US = dict(zip(UNIT_FR, ["g", "ml", "each", "can", "pack", "slice", "clove", "bottle", "jar", "bag"]))
UNITES = T(UNIT_FR, US_UK(["lb", "oz", "cup", "tbsp", "each", "can", "pack", "slice", "clove", "bottle", "jar", "bag"],
                          list(UNIT_UK.values())))

LB, OZ, CUP = ("lb", 1 / 453.6, 0.25), ("oz", 1 / 28.35, 1), ("cup", 1 / 240, 0.25)
# (ingrédient, rayon, unité, achat régulier (exemple), nom américain, nom britannique,
#  conversion américaine (unité, facteur depuis g ou ml, pas d'arrondi) ou None si la quantité ne change pas)
INGREDIENTS = [
    ("Pommes de terre", R_FL, "g", None, "Potatoes", "Potatoes", LB),
    ("Oignon", R_FL, "pièce", None, "Onion", "Onion", None),
    ("Ail", R_FL, "gousse", None, "Garlic", "Garlic", None),
    ("Carotte", R_FL, "pièce", None, "Carrot", "Carrot", None),
    ("Courgette", R_FL, "pièce", None, "Zucchini", "Courgette", None),
    ("Aubergine", R_FL, "pièce", None, "Eggplant", "Aubergine", None),
    ("Poivron", R_FL, "pièce", None, "Bell pepper", "Pepper", None),
    ("Tomate", R_FL, "pièce", None, "Tomato", "Tomato", None),
    ("Poireau", R_FL, "pièce", None, "Leek", "Leek", None),
    ("Brocoli", R_FL, "pièce", None, "Broccoli", "Broccoli", None),
    ("Salade verte", R_FL, "pièce", None, "Lettuce", "Lettuce", None),
    ("Citron", R_FL, "pièce", None, "Lemon", "Lemon", None),
    ("Bananes", R_FL, "pièce", 6, "Bananas", "Bananas", None),
    ("Pommes", R_FL, "pièce", 6, "Apples", "Apples", None),
    ("Bœuf haché", R_BP, "g", None, "Ground beef", "Beef mince", LB),
    ("Poulet entier", R_BP, "pièce", None, "Whole chicken", "Whole chicken", None),
    ("Blanc de poulet", R_BP, "g", None, "Chicken breast", "Chicken breast", LB),
    ("Lardons", R_BP, "g", None, "Bacon", "Bacon lardons", OZ),
    ("Jambon", R_BP, "tranche", None, "Ham", "Ham", None),
    ("Pavé de saumon", R_BP, "pièce", None, "Salmon fillet", "Salmon fillet", None),
    ("Œufs", R_CR, "pièce", None, "Eggs", "Eggs", None),
    ("Lait", R_CR, "ml", None, "Milk", "Milk", CUP),
    ("Crème fraîche", R_CR, "ml", None, "Heavy cream", "Crème fraîche", CUP),
    ("Beurre", R_CR, "g", None, "Butter", "Butter", ("tbsp", 1 / 14.2, 1)),
    ("Gruyère râpé", R_CR, "g", None, "Shredded Swiss cheese", "Grated Gruyère", OZ),
    ("Parmesan", R_CR, "g", None, "Parmesan", "Parmesan", OZ),
    ("Fromage en tranches", R_CR, "tranche", None, "Cheese slices", "Cheese slices", None),
    ("Yaourts", R_CR, "pièce", 8, "Yogurt", "Yoghurts", None),
    ("Pâte brisée", R_CR, "pièce", None, "Pie crust", "Shortcrust pastry", None),
    ("Baguette", R_BO, "pièce", 4, "Baguette", "Baguette", None),
    ("Pain de mie", R_BO, "paquet", None, "Sandwich bread", "Sliced bread", None),
    ("Pâtes", R_ES, "g", None, "Pasta", "Pasta", LB),
    ("Riz", R_ES, "g", None, "Rice", "Rice", ("cup", 1 / 185, 0.25)),
    ("Semoule", R_ES, "g", None, "Couscous", "Couscous", ("cup", 1 / 175, 0.25)),
    ("Feuilles de lasagne", R_ES, "g", None, "Lasagna noodles", "Lasagne sheets", OZ),
    ("Coulis de tomate", R_ES, "g", None, "Marinara sauce", "Passata", ("jar", 1 / 500, 0.5)),
    ("Tomates concassées", R_ES, "boîte", None, "Diced tomatoes", "Chopped tomatoes", None),
    ("Haricots rouges", R_ES, "boîte", None, "Kidney beans", "Kidney beans", None),
    ("Maïs", R_ES, "boîte", None, "Corn", "Sweetcorn", None),
    ("Thon", R_ES, "boîte", None, "Tuna", "Tuna", None),
    ("Lait de coco", R_ES, "boîte", None, "Coconut milk", "Coconut milk", None),
    ("Bouillon cube", R_ES, "pièce", None, "Bouillon cube", "Stock cube", None),
    ("Huile d'olive", R_ES, "bouteille", None, "Olive oil", "Olive oil", None),
    ("Farine", R_SU, "g", None, "Flour", "Flour", ("cup", 1 / 125, 0.25)),
    ("Sucre", R_SU, "g", None, "Sugar", "Sugar", ("cup", 1 / 200, 0.25)),
    ("Café", R_SU, "paquet", 1, "Coffee", "Coffee", None),
    ("Confiture", R_SU, "pot", None, "Jam", "Jam", None),
    ("Légumes surgelés", R_SG, "sachet", None, "Frozen vegetables", "Frozen veg", None),
    ("Eau (pack)", R_BS, "pièce", 1, "Bottled water (pack)", "Bottled water (pack)", None),
    ("Jus d'orange", R_BS, "bouteille", None, "Orange juice", "Orange juice", None),
    ("Papier toilette", R_HM, "paquet", None, "Toilet paper", "Toilet roll", None),
    ("Liquide vaisselle", R_HM, "bouteille", None, "Dish soap", "Washing-up liquid", None),
    ("Lessive", R_HM, "bouteille", None, "Laundry detergent", "Laundry detergent", None),
]
_ING = {i[0]: i for i in INGREDIENTS}


def ing_name(fr):
    i = _ING[fr]
    return T(fr, US_UK(i[4], i[5]))


def ing_unit(fr):
    i = _ING[fr]
    if not US:
        return T(i[2], UNIT_UK[i[2]])
    return i[6][0] if i[6] else UNIT_US[i[2]]


def ing_qty(fr, q):
    """Quantité dans l'unité de la langue : identique en grammes, convertie et arrondie en mesures américaines."""
    conv = _ING[fr][6]
    if not US or conv is None:
        return q
    _, factor, step = conv
    v = max(step, round(q * factor / step) * step)
    return int(v) if v == int(v) else v


# Recettes pour 4 personnes : ((nom français, américain, britannique), [(ingrédient, quantité métrique), ...])
RECETTES = [
    (("Pâtes bolognaise", "Spaghetti bolognese", "Spaghetti bolognese"),
     [("Pâtes", 400), ("Bœuf haché", 400), ("Coulis de tomate", 500), ("Oignon", 1), ("Carotte", 1),
      ("Parmesan", 50)]),
    (("Poulet rôti et pommes de terre", "Roast chicken & potatoes", "Roast chicken & potatoes"),
     [("Poulet entier", 1), ("Pommes de terre", 1000), ("Ail", 3)]),
    (("Gratin dauphinois", "Potatoes au gratin", "Potato gratin"),
     [("Pommes de terre", 1200), ("Crème fraîche", 400), ("Lait", 500), ("Ail", 1), ("Gruyère râpé", 100)]),
    (("Quiche lorraine", "Quiche Lorraine", "Quiche Lorraine"),
     [("Pâte brisée", 1), ("Lardons", 200), ("Œufs", 3), ("Crème fraîche", 200), ("Lait", 200),
      ("Gruyère râpé", 80), ("Salade verte", 1)]),
    (("Chili con carne", "Chili con carne", "Chilli con carne"),
     [("Bœuf haché", 500), ("Haricots rouges", 1), ("Tomates concassées", 1), ("Oignon", 1), ("Poivron", 1),
      ("Riz", 300)]),
    (("Curry de poulet et riz", "Chicken curry & rice", "Chicken curry & rice"),
     [("Blanc de poulet", 600), ("Lait de coco", 1), ("Oignon", 1), ("Courgette", 1), ("Riz", 300)]),
    (("Soupe de légumes", "Vegetable soup", "Vegetable soup"),
     [("Carotte", 4), ("Pommes de terre", 400), ("Poireau", 2), ("Oignon", 1), ("Bouillon cube", 2)]),
    (("Omelette et salade", "Omelet & salad", "Omelette & salad"),
     [("Œufs", 8), ("Gruyère râpé", 50), ("Salade verte", 1), ("Tomate", 2)]),
    (("Saumon, riz et brocoli", "Salmon, rice & broccoli", "Salmon, rice & broccoli"),
     [("Pavé de saumon", 4), ("Riz", 300), ("Brocoli", 1), ("Citron", 1)]),
    (("Lasagnes", "Lasagna", "Lasagne"),
     [("Feuilles de lasagne", 250), ("Bœuf haché", 500), ("Coulis de tomate", 500), ("Lait", 500), ("Beurre", 50),
      ("Farine", 50), ("Gruyère râpé", 100), ("Oignon", 1)]),
    (("Hachis parmentier", "Shepherd's pie", "Cottage pie"),
     [("Pommes de terre", 1000), ("Bœuf haché", 500), ("Lait", 200), ("Beurre", 50), ("Oignon", 1),
      ("Gruyère râpé", 80)]),
    (("Croque-monsieur et salade", "Grilled ham & cheese + salad", "Ham & cheese toastie + salad"),
     [("Pain de mie", 1), ("Jambon", 4), ("Fromage en tranches", 8), ("Beurre", 30), ("Salade verte", 1)]),
    (("Ratatouille et semoule", "Ratatouille & couscous", "Ratatouille & couscous"),
     [("Courgette", 2), ("Aubergine", 1), ("Poivron", 2), ("Tomate", 4), ("Oignon", 1), ("Semoule", 300)]),
    (("Pâtes carbonara", "Pasta carbonara", "Pasta carbonara"),
     [("Pâtes", 400), ("Lardons", 200), ("Œufs", 4), ("Parmesan", 80)]),
    (("Crêpes", "Crepes", "Crêpes"),
     [("Farine", 250), ("Œufs", 4), ("Lait", 500), ("Beurre", 50), ("Sucre", 50)]),
    (("Salade composée", "Tuna salad bowl", "Tuna salad"),
     [("Salade verte", 1), ("Tomate", 3), ("Maïs", 1), ("Thon", 2), ("Œufs", 4)]),
]
_REC = {names[0]: T(names[0], US_UK(names[1], names[2])) for names, _ in RECETTES}
OTHER = {"Restes": T("Restes", "Leftovers"), "Restaurant": T("Restaurant", "Eating out")}


def rname(fr):
    return _REC.get(fr) or OTHER[fr]


SEMAINE_EXEMPLE = [
    ("Salade composée", "Soupe de légumes", T("Faire la soupe en double", "Make a double batch of soup")),
    ("Pâtes bolognaise", "Omelette et salade", None),
    ("Croque-monsieur et salade", "Curry de poulet et riz", None),
    ("Restes", "Quiche lorraine", None),
    ("Saumon, riz et brocoli", "Pâtes carbonara", None),
    ("Restaurant", "Lasagnes", T("Anniversaire de Léo", "Leo's birthday")),
    ("Poulet rôti et pommes de terre", "Crêpes", T("Crêpes : préparer la pâte le matin",
                                                    "Crepes: make the batter in the morning")),
]
JOURS = T(["Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche"],
          ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"])

# Emplacements
I0, I1 = 6, 205         # Ingrédients : 200 lignes
R0, R1 = 6, 805         # Recettes : 800 lignes (une par ingrédient)
S0, S1 = 8, 14          # Semaine : lundi → dimanche
L0, L1 = 5, 154         # Liste de courses : 150 lignes
PLANNING = f"{S_SEM}!$C${S0}:$D${S1}"
ING = lambda col: f"{S_ING}!${col}${I0}:${col}${I1}"  # noqa: E731
REC = lambda col: f"{S_REC}!${col}${R0}:${col}${R1}"  # noqa: E731
FACTOR = f"{S_LIS}!$B$2"


def build(example: bool):
    wb = new_workbook(NAME)
    guide = wb.active
    guide.title = S_GUIDE
    sem = wb.create_sheet(S_SEM)
    lst = wb.create_sheet(S_LST)
    rec = wb.create_sheet(S_REC)
    ing = wb.create_sheet(S_ING)
    lis = wb.create_sheet(S_LIS)

    build_listes(lis)
    build_ingredients(ing, example)
    build_recettes(rec)
    build_semaine(sem, example)
    build_liste(lst, example)
    build_guide(guide, NAME, T("Choisissez vos repas de la semaine : la liste de courses se fait toute seule, "
                               "rangée par rayon.",
                               US_UK("Plan your meals for the week: your grocery list builds itself, "
                                     "sorted by aisle.",
                                     "Plan your meals for the week: your shopping list builds itself, "
                                     "sorted by aisle.")), GUIDE_STEPS, GUIDE_TIPS)
    lis.sheet_state = "hidden"
    wb.active = 0
    return wb


def build_listes(ws):
    setup(ws, C_MUTED)
    put(ws, "A1", T("Recettes (sans doublon)", "Recipes (unique)"), f=font(bold=True))
    for k in range(1, 201):
        ws[f"A{k + 1}"] = f'=IFERROR(INDEX({REC("A")},MATCH({k},{REC("H")},0)),"")'
    put(ws, "B1", T("Coefficient personnes", "People factor"), f=font(bold=True))
    ws["B2"] = (f"=IF(OR(N({S_SEM}!$B$4)=0,N({S_REC}!$B$3)=0),1,{S_SEM}!$B$4/{S_REC}!$B$3)")
    put(ws, "D1", T("Rayons", "Aisles"), f=font(bold=True))
    for i, r in enumerate(RAYONS):
        ws[f"D{i + 2}"] = r
    put(ws, "E1", T("Unités", "Units"), f=font(bold=True))
    for i, u in enumerate(UNITES):
        ws[f"E{i + 2}"] = u
    if LANG == "en":
        put(ws, "F1", "Months", f=font(bold=True))
        for i, m in enumerate(MONTHS_SHORT):
            ws[f"F{i + 2}"] = m


def build_ingredients(ws, example):
    setup(ws, C_MUTED, {"A": 26, "B": 22, "C": 11, "D": 16, "E": 16, "F": 10, "G": 10})
    title(ws, "A1", T("Mes ingrédients", "My ingredients"),
          T("Le catalogue de vos ingrédients, chacun avec son rayon. "
            "Ajoutez les nouveaux à la fin de la liste, sans laisser de ligne vide.",
            "Your ingredient list, each with its aisle. Add new ones at the end of the list, "
            "with no empty row."), "A2")
    header_row(ws, 5, 1, T(["Ingrédient", "Rayon", "Unité", "Achat régulier (chaque semaine)",
                            "À acheter cette semaine"],
                           ["Ingredient", "Aisle", "Unit", "Regular buy (every week)", "To buy this week"]),
               height=32)
    rayon_n = len(RAYONS)
    round_fr = 'IF(OR(C{r}="g",C{r}="ml"),ROUND(G{r},0),ROUNDUP(ROUND(G{r},3),0))'
    round_us = 'IF(OR(C{r}="lb",C{r}="cup"),CEILING(ROUND(G{r},3),0.25),ROUNDUP(ROUND(G{r},3),0))'
    rounding = round_us if US else round_fr
    for i, r in enumerate(range(I0, I1 + 1)):
        if i < len(INGREDIENTS):
            fr, rayon, _, regular = INGREDIENTS[i][:4]
            name, unit = ing_name(fr), ing_unit(fr)
        else:
            name = rayon = unit = regular = None
        put(ws, f"A{r}", name, bg=C_INPUT, border=BOX)
        put(ws, f"B{r}", rayon, bg=C_INPUT, border=BOX)
        put(ws, f"C{r}", unit, bg=C_INPUT, border=BOX, align=CENTER)
        put(ws, f"D{r}", regular if example else None, bg=C_INPUT, border=BOX, align=CENTER)
        # G (caché) : besoin brut = recettes de la semaine + achat régulier
        ws[f"G{r}"] = f'=IF(A{r}="",0,SUMIF({REC("B")},A{r},{REC("G")})+N(D{r}))'
        put(ws, f"E{r}", f'=IF(OR(A{r}="",G{r}=0),"",{rounding.format(r=r)})',
            bg=C_CALC, border=BOX, align=CENTER, f=font(bold=True, color=C_GREEN))
        # F (caché) : clé de tri = rayon puis ligne
        ws[f"F{r}"] = (f'=IF(N(E{r})>0,IFERROR(MATCH(B{r},{S_LIS}!$D$2:$D${rayon_n + 1},0),99)*1000+ROW(),"")')
    ws.column_dimensions["F"].hidden = True
    ws.column_dimensions["G"].hidden = True
    list_validation(ws, f"B{I0}:B{I1}", f"{S_LIS}!$D$2:$D${rayon_n + 1}",
                    T("Choisissez un rayon dans la liste.", "Pick an aisle from the list."))
    list_validation(ws, f"C{I0}:C{I1}", f"{S_LIS}!$E$2:$E${len(UNITES) + 1}",
                    T("Unité inhabituelle : vérifiez qu'elle est bien écrite.",
                      "Unusual unit: check the spelling."), strict=False)
    ws.freeze_panes = f"A{I0}"
    fit_width(ws)


def build_recettes(ws):
    setup(ws, C_CORAL, {"A": 32, "B": 26, "C": 11, "D": 11})
    title(ws, "A1", T("Mes recettes", "My recipes"),
          T("Une ligne par ingrédient, avec le nom de la recette sur chaque ligne. "
            "Les quantités sont dans l'unité de l'onglet Ingrédients.",
            "One row per ingredient, with the recipe name on every row. "
            "Quantities use the unit from the Ingredients tab."), "A2")
    put(ws, "A3", T("Quantités prévues pour (personnes)", "Quantities are for (people)"), f=font(bold=True),
        align=RIGHT)
    put(ws, "B3", 4, bg=C_INPUT, border=BOX, align=CENTER, f=font(11, True))
    header_row(ws, 5, 1, T(["Recette", "Ingrédient", "Quantité", "Unité"], ["Recipe", "Ingredient", "Qty", "Unit"]))

    rows = [(_REC[names[0]], ing_name(ing), ing_qty(ing, q)) for names, items in RECETTES for ing, q in items]
    ws["H5"] = 0
    for i, r in enumerate(range(R0, R1 + 1)):
        name, ingr, qty = rows[i] if i < len(rows) else (None, None, None)
        put(ws, f"A{r}", name, bg=C_INPUT, border=BOX)
        put(ws, f"B{r}", ingr, bg=C_INPUT, border=BOX)
        put(ws, f"C{r}", qty, bg=C_INPUT, border=BOX, align=CENTER)
        put(ws, f"D{r}", f'=IF(B{r}="","",IFERROR(INDEX({ING("C")},MATCH(B{r},{ING("A")},0)),"?"))',
            bg=C_CALC, border=BOX, align=CENTER, f=font(9, color=C_MUTED))
        # Colonnes cachées : E = nombre de fois au menu, G = quantité à acheter, H = n° de recette unique
        ws[f"E{r}"] = f'=IF(A{r}="",0,COUNTIF({PLANNING},A{r}))'
        ws[f"G{r}"] = f'=IF(ISNUMBER(C{r}),C{r}*E{r}*{FACTOR},0)'
        ws[f"H{r}"] = f'=IF(A{r}="","",IF(COUNTIF($A${R0}:A{r},A{r})=1,MAX($H$5:H{r - 1})+1,""))'
    for col in "EFGH":
        ws.column_dimensions[col].hidden = True

    new_recipe = f'AND($A{R0}<>"",$A{R0}<>$A{R0 - 1})'
    top = Border(top=Side(style="medium", color=C_CORAL))
    ws.conditional_formatting.add(f"B{R0}:D{R1}", FormulaRule(formula=[new_recipe], border=top))
    ws.conditional_formatting.add(f"A{R0}:A{R1}", FormulaRule(formula=[new_recipe], border=top,
                                                              font=Font(name=FONT, bold=True, color=C_DARK)))
    ws.conditional_formatting.add(f"A{R0}:A{R1}", FormulaRule(formula=[f'AND($A{R0}<>"",$A{R0}=$A{R0 - 1})'],
                                                              font=Font(name=FONT, color="B8BEC6")))
    list_validation(ws, f"B{R0}:B{R1}", ING("A"),
                    T("Choisissez un ingrédient de la liste. Pour un nouvel ingrédient, "
                      "ajoutez-le d'abord dans l'onglet Ingrédients.",
                      "Pick an ingredient from the list. For a new ingredient, "
                      "add it to the Ingredients tab first."))
    ws.freeze_panes = f"A{R0}"
    fit_width(ws)


def build_semaine(ws, example):
    setup(ws, C_GREEN, {"A": 14, "B": 12, "C": 32, "D": 32, "E": 30})
    ws.merge_cells("A1:E1")
    put(ws, "A1", T("Menus de la semaine", "Weekly meal plan"), f=font(18, True, C_DARK))
    ws.row_dimensions[1].height = 30
    put(ws, "A3", T("Semaine du", "Week of"), f=font(bold=True), align=RIGHT)
    put(ws, "B3", dt.date(2027, 1, 4) if example else None, bg=C_INPUT, border=BOX, fmt=DATE, align=CENTER,
        f=font(bold=True))
    put(ws, "A4", T("Personnes", "People"), f=font(bold=True), align=RIGHT)
    put(ws, "B4", 4, bg=C_INPUT, border=BOX, align=CENTER, f=font(bold=True))

    tile(ws, "D3", "D4", T("REPAS PRÉVUS", "MEALS PLANNED"), f'=COUNTA(C{S0}:D{S1})&" / 14"', C_GREEN, C_GREEN_L,
         fmt="General")
    tile(ws, "E3", "E4", T("ARTICLES À ACHETER", "ITEMS TO BUY"), f"=COUNT({ING('F')})", C_CORAL, C_CORAL_L, fmt="0")
    ws.row_dimensions[3].height = 20
    ws.row_dimensions[4].height = 32

    header_row(ws, S0 - 1, 1, T(["Jour", "Date", "Midi", "Soir", "Notes"],
                                ["Day", "Date", "Lunch", "Dinner", "Notes"]), height=24)
    for i, r in enumerate(range(S0, S1 + 1)):
        put(ws, f"A{r}", JOURS[i], f=font(11, True, C_WHITE), bg=C_DARK if i < 5 else C_GREEN, border=BOX,
            align=LEFT)
        put(ws, f"B{r}", f'=IF($B$3="","",$B$3-WEEKDAY($B$3,2)+{i + 1})', bg=C_CALC, border=BOX,
            fmt=DATE_SHORT, align=CENTER, f=font(color=C_MUTED))
        if example:
            midi, soir, note = SEMAINE_EXEMPLE[i]
            midi, soir = rname(midi), rname(soir)
        else:
            midi = soir = note = None
        put(ws, f"C{r}", midi, bg=C_INPUT, border=BOX, align=WRAP, f=font(11))
        put(ws, f"D{r}", soir, bg=C_INPUT, border=BOX, align=WRAP, f=font(11))
        put(ws, f"E{r}", note, bg=C_INPUT, border=BOX, align=WRAP, f=font(9, italic=True, color=C_MUTED))
        ws.row_dimensions[r].height = 36
    list_validation(ws, f"C{S0}:D{S1}", f"{S_LIS}!$A$2:$A$201",
                    T("Ce plat n'est pas dans vos recettes : il n'ajoutera rien à la liste de courses.",
                      "This dish isn't in your recipes: it won't add anything to the list."),
                    strict=False)
    put(ws, f"A{S1 + 2}", T("Choisissez les plats dans la liste, ou écrivez « Restes », « Restaurant »… "
                            "La liste de courses se met à jour toute seule.",
                            "Pick dishes from the list, or type “Leftovers”, “Eating out”… "
                            "The list updates by itself."), f=font(9, italic=True, color=C_MUTED))
    fit_width(ws, landscape=True)


def week_title():
    monday = f"{S_SEM}!$B$3-WEEKDAY({S_SEM}!$B$3,2)+1"
    if LANG == "fr":
        return ('="Liste de courses"&IF(Semaine!$B$3="","",'
                '" – semaine du "&TEXT(DAY(Semaine!$B$3-WEEKDAY(Semaine!$B$3,2)+1),"00")&"/"&'
                'TEXT(MONTH(Semaine!$B$3-WEEKDAY(Semaine!$B$3,2)+1),"00"))')
    month = f"INDEX({S_LIS}!$F$2:$F$13,MONTH({monday}))"
    when = US_UK(f'{month}&" "&DAY({monday})', f'DAY({monday})&" "&{month}')
    return f'="{S_LST}"&IF({S_SEM}!$B$3="",""," – week of "&{when})'


def build_liste(ws, example):
    setup(ws, C_GREEN, {"A": 20, "B": 28, "C": 11, "D": 10, "E": 6, "F": 3, "G": 28, "H": 6})
    ws.merge_cells("A1:H1")
    put(ws, "A1", week_title(), f=font(18, True, C_DARK))
    ws.row_dimensions[1].height = 30
    put(ws, "A2", T(f"Se remplit toute seule à partir des menus. Cochez {CHECK} ce qui est dans le panier.",
                    US_UK(f"Fills itself from your meal plan. Check {CHECK} what's in your cart.",
                          f"Fills itself from your meal plan. Tick {CHECK} what's in your trolley.")),
        f=font(9, italic=True, color=C_MUTED))
    header_row(ws, L0 - 1, 1, T(["Rayon", "Article", "Quantité", "Unité", CHECK],
                                ["Aisle", "Item", "Qty", "Unit", CHECK]))
    header_row(ws, L0 - 1, 7, [T("Autres courses", "Other items"), CHECK], color=C_CORAL)

    for k, r in enumerate(range(L0, L1 + 1), start=1):
        # Colonnes cachées : L = clé de tri, M = ligne dans Ingrédients, K = rayon
        ws[f"L{r}"] = f'=IFERROR(SMALL({ING("F")},{k}),"")'
        ws[f"M{r}"] = f'=IF(L{r}="","",MOD(L{r},1000)-{I0 - 1})'
        ws[f"K{r}"] = (f'=IF(M{r}="","",IF(INDEX({ING("B")},M{r})="","{T("Autres", "Other")}",'
                       f'INDEX({ING("B")},M{r})))')
        put(ws, f"A{r}", f'=IF(K{r}=K{r - 1},"",K{r})', f=font(9, True, C_DARK), border=BOX)
        put(ws, f"B{r}", f'=IF(M{r}="","",INDEX({ING("A")},M{r}))', bg=C_CALC, border=BOX)
        put(ws, f"C{r}", f'=IF(M{r}="","",INDEX({ING("E")},M{r}))', bg=C_CALC, border=BOX, align=CENTER,
            f=font(bold=True))
        put(ws, f"D{r}", f'=IF(M{r}="","",INDEX({ING("C")},M{r}))', bg=C_CALC, border=BOX, align=CENTER,
            f=font(9, color=C_MUTED))
        put(ws, f"E{r}", None, bg=C_INPUT, border=BOX, align=CENTER, f=font(12, True, C_GREEN))
    for r in range(L0, L0 + 40):
        put(ws, f"G{r}", None, bg=C_INPUT, border=BOX)
        put(ws, f"H{r}", None, bg=C_INPUT, border=BOX, align=CENTER, f=font(12, True, C_GREEN))
    for col in "KLM":
        ws.column_dimensions[col].hidden = True

    check_column(ws, f"E{L0}:E{L1}", f"B{L0}:D{L1}", L0)
    check_column(ws, f"H{L0}:H{L0 + 39}", f"G{L0}:G{L0 + 39}", L0)
    ws.conditional_formatting.add(f"A{L0}:E{L1}", FormulaRule(formula=[f'$A{L0}<>""'],
                                                              border=Border(top=Side(style="medium", color=C_DARK))))
    if example:
        for r in (L0, L0 + 1, L0 + 2):
            ws[f"E{r}"] = CHECK
        ws[f"G{L0}"] = T("Piles", "Batteries")
        ws[f"G{L0 + 1}"] = T("Shampoing", "Shampoo")
        ws[f"G{L0 + 2}"] = T("Fleurs pour samedi", "Flowers for Saturday")
    unlock(ws, f"E{L0}:E{L1}", f"G{L0}:H{L0 + 39}")
    ws.protection.sheet = True
    ws.freeze_panes = f"A{L0}"
    fit_width(ws)


GUIDE_STEPS = T([
    ("Semaine", "Indiquez la date et le nombre de personnes, puis choisissez les plats du midi et du soir "
                "dans la liste. Vous pouvez aussi écrire « Restes » ou « Restaurant »."),
    ("Liste de courses", f"Elle se remplit toute seule, rangée par rayon, avec les quantités adaptées au nombre "
                         f"de personnes. Cochez {CHECK} au fur et à mesure dans le magasin."),
    ("Recettes", "16 recettes de tous les jours sont déjà prêtes. Ajoutez les vôtres : une ligne par "
                 "ingrédient, avec le nom de la recette sur chaque ligne."),
    ("Ingrédients", "Le catalogue des ingrédients avec leur rayon. Notez dans « Achat régulier » ce que vous "
                    "achetez chaque semaine (pain, yaourts…) : ça s'ajoute tout seul à la liste."),
], [
    ("Week", "Enter the date and the number of people, then pick lunch and dinner from the list. "
             "You can also type “Leftovers” or “Eating out”."),
    (S_LST, f"It fills itself, sorted by aisle, with quantities adjusted to the number of people. "
            f"{US_UK('Check', 'Tick')} {CHECK} items off as you shop."),
    ("Recipes", "16 everyday recipes are ready to go. Add your own: one row per ingredient, with the "
                "recipe name on every row."),
    ("Ingredients", "Your ingredient list with aisles. In “Regular buy”, note what you buy every week "
                    "(bread, yogurt…): it's added to the list automatically."),
])
GUIDE_TIPS = T([
    f"Nouvelle semaine : changez la date, choisissez les nouveaux plats et effacez les {CHECK} de la liste de courses.",
    "Un nouvel ingrédient s'ajoute à la fin de l'onglet Ingrédients ; il sera rangé tout seul dans son rayon "
    "sur la liste de courses.",
    "Les quantités en grammes et en millilitres sont arrondies, les autres (pièces, boîtes…) sont arrondies "
    "au-dessus.",
    "Les plats écrits à la main (« Restes », « Restaurant »…) n'ajoutent rien à la liste de courses.",
    "L'onglet Liste de courses est protégé pour éviter d'effacer un calcul. Pour le modifier : "
    "menu Révision > Ôter la protection de la feuille (pas de mot de passe).",
    "Fonctionne avec Excel, LibreOffice et Google Sheets. Ouvrez la liste sur votre téléphone dans le magasin !",
], [
    f"New week: change the date, pick the new dishes and clear the {CHECK} marks on the list.",
    "Add a new ingredient at the end of the Ingredients tab: it will be sorted into its aisle on the list "
    "automatically.",
    US_UK("Pounds and cups are rounded up to the nearest quarter, other units (ounces, cans…) to a whole number.",
          "Grams and millilitres are rounded, other units (tins, packs…) are rounded up."),
    "Dishes typed by hand (“Leftovers”, “Eating out”…) don't add anything to the list.",
    f"The {S_LST} tab is protected so a formula can't be deleted by mistake. "
    "To edit it: Review > Unprotect Sheet (no password).",
    "Works with Excel, LibreOffice and Google Sheets. Open the list on your phone at the store!",
])


if __name__ == "__main__":
    for example in (False, True):
        wb = build(example)
        if LANG == "fr":
            path = OUT / file_name("Menus_et_courses", "", example)
        else:   # pas de prix dans ce modèle : les deux versions anglaises diffèrent par les mesures
            path = OUT / f"Meal_Planner_Grocery_List_{US_UK('US', 'Metric')}{'_example' if example else ''}.xlsx"
        wb.save(path)
        print("écrit :", path)
