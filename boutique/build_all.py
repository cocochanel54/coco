#!/usr/bin/env python3
"""Refabrique tous les modèles de la boutique : français (€), anglais américain ($) et britannique (£),
puis le ZIP du pack.

Usage : python3 build_all.py
Les fichiers n'ont pas de valeurs précalculées : Excel et Google Sheets calculent tout à l'ouverture.
"""
import os
import subprocess
import sys
from pathlib import Path

SHOP = Path(__file__).resolve().parent
BUILDERS = ["budget/build_budget.py", "menus/build_menus.py", "epargne/build_epargne.py",
            "comptes/build_comptes.py", "mariage/build_mariage.py"]
VARIANTS = [("fr", "EUR"), ("en", "USD"), ("en", "GBP")]

for lang, cur in VARIANTS:
    env = dict(os.environ, BOUTIQUE_LANG=lang, BOUTIQUE_CUR=cur)
    for b in BUILDERS:
        subprocess.run([sys.executable, str(SHOP / b)], env=env, check=True)
subprocess.run([sys.executable, str(SHOP / "pack" / "build_pack.py")], check=True)
