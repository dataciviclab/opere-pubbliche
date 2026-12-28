"""Regression test: classificazione territoriale e scelta della localizzazione.

Protegge le correzioni discusse in
https://github.com/dataciviclab/opere-pubbliche/pull/40#issuecomment-8156259829:

1. ogni regione sta nella sua ripartizione ISTAT, con la grafia di OpenCUP
   (`FRIULI-VENEZIA GIULIA` col trattino: senza, finiva in `SUD+ISOLE`);
2. progetti nazionali, esteri e regioni non riconosciute hanno una voce propria:
   nessun valore finisce in una ripartizione per esclusione;
3. un CUP con localita' in piu' regioni ottiene sempre la stessa, qualunque sia
   l'ordine delle righe in ingresso;
4. `op_cup_lab` (clean) e `opencup_progetti` (mart_territorio) usano la stessa
   logica, che e' scritta in due file.
"""

from __future__ import annotations

import re
from itertools import permutations
from pathlib import Path

import duckdb
import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]
COMPOSE_SQL = REPO_ROOT / "compose" / "op-cup-lab" / "sql" / "clean.sql"
MART_SQL = REPO_ROOT / "datasets" / "opencup-progetti" / "sql" / "mart_territorio.sql"

RIPARTIZIONI = {
    "NORD-OVEST": ["PIEMONTE", "VALLE D'AOSTA", "LIGURIA", "LOMBARDIA"],
    "NORD-EST": ["TRENTINO-ALTO ADIGE", "VENETO", "FRIULI-VENEZIA GIULIA", "EMILIA-ROMAGNA"],
    "CENTRO": ["TOSCANA", "UMBRIA", "MARCHE", "LAZIO"],
    "SUD": ["ABRUZZO", "MOLISE", "CAMPANIA", "PUGLIA", "BASILICATA", "CALABRIA"],
    "ISOLE": ["SICILIA", "SARDEGNA"],
}

# (stato, regione, area attesa); stato None = CUP senza localizzazione
CASI = [("ITALIA", regione, area) for area, regioni in RIPARTIZIONI.items() for regione in regioni] + [
    ("ITALIA", "TUTTE", "NAZIONALE"),
    ("FRANCIA", "TUTTE", "ESTERO"),
    ("ITALIA", "REGIONE NUOVA", "NON CLASSIFICATA"),
    ("ITALIA", "FRIULI VENEZIA GIULIA", "NON CLASSIFICATA"),
    ("ITALIA", None, "NON CLASSIFICATA"),
    (None, None, "NON CLASSIFICATA"),
]

# Input del compose che qui non servono: tabelle vuote con le sole colonne lette
VUOTI = {
    "fonti": "cup VARCHAR, copertura_finanziaria VARCHAR",
    "pnrr_progetti": "cup VARCHAR, missione VARCHAR, stato_avanzamento VARCHAR, fin_pnrr DOUBLE, fin_totale DOUBLE",
    "pnrr_gare": "cup VARCHAR, importo_aggiudicazione DOUBLE",
    "pnrr_pagamenti": "cup VARCHAR, pagamento_pnrr DOUBLE, pagamento_totale DOUBLE",
    "anac_cup": "cig VARCHAR, cup VARCHAR",
    "anac_aggiudicazioni": (
        "cig VARCHAR, id_aggiudicazione INTEGER, importo_aggiudicazione DOUBLE, data_aggiudicazione_definitiva DATE"
    ),
    "anac_stati_avanzamento": "cig VARCHAR, flag_ritardo VARCHAR, importo_quota DOUBLE, data_emissione_sal DATE",
    "anac_quadro_economico": (
        "cig VARCHAR, id_aggiudicazione INTEGER, data DATE, descrizione_evento VARCHAR, dettaglio_evento VARCHAR, "
        "importo_lavori DOUBLE, importo_servizi DOUBLE, importo_forniture DOUBLE"
    ),
    "opencoesione_progetti": "CUP VARCHAR, FINANZ_TOTALE_PUBBLICO DOUBLE",
    "silos": (
        "cup VARCHAR, denominazione VARCHAR, sistema_infrastrutturale VARCHAR, stato_attuazione VARCHAR, "
        "costi_mln_euro DOUBLE, disponibilita_mln_euro DOUBLE"
    ),
}


def _esegui(tmp_path: Path, localita: list[tuple], cup: list[str]) -> tuple[dict, list[tuple]]:
    """Esegue le due query sugli stessi dati: ``{cup: (regione, area)}`` e righe del mart."""
    con = duckdb.connect()
    con.execute("SET threads = 1")
    con.execute(
        "CREATE TABLE localizzazione (cup VARCHAR, stato VARCHAR, regione VARCHAR, "
        "provincia VARCHAR, comune VARCHAR, codice_comune VARCHAR)"
    )
    if localita:
        con.executemany("INSERT INTO localizzazione VALUES (?, ?, ?, ?, ?, ?)", localita)
    con.execute(
        "CREATE TABLE progetti (cup VARCHAR, anno_decisione INTEGER, stato_progetto VARCHAR, "
        "costo_progetto DOUBLE, finanziamento_progetto DOUBLE, soggetto_titolare VARCHAR, "
        "settore_intervento VARCHAR, descrizione_intervento VARCHAR, cup_master VARCHAR)"
    )
    # il CUP fa da settore: nel mart ogni CUP resta riconoscibile
    con.executemany(
        "INSERT INTO progetti VALUES (?, 2020, 'ATTIVO', 1e9, 5e8, 'SA', ?, 'd', NULL)",
        [(c, c) for c in cup],
    )
    for nome, colonne in VUOTI.items():
        con.execute(f"CREATE TABLE {nome} ({colonne})")

    sql = {"compose": COMPOSE_SQL.read_text(encoding="utf-8"), "mart": MART_SQL.read_text(encoding="utf-8")}
    for nome in ["localizzazione", "progetti", *VUOTI]:
        file = tmp_path / f"{nome}.parquet"
        con.execute(f"COPY {nome} TO '{file.as_posix()}' (FORMAT PARQUET)")
        for query, testo in sql.items():
            sql[query] = re.sub(rf"\{{support\.{nome}\.(clean|path)\}}", file.as_posix(), testo)

    con.execute("CREATE VIEW clean_input AS SELECT * FROM progetti")
    compose = {
        c: (regione, area)
        for c, regione, area in con.execute(f"SELECT cup, regione, area FROM ({sql['compose']})").fetchall()
    }
    mart = con.execute(
        "SELECT settore_intervento, regione, area, n_cup, costo_mld, finanziamento_mld "
        f"FROM ({sql['mart']})"
    ).fetchall()
    con.close()
    return compose, mart


@pytest.mark.regression
def test_ogni_valore_ha_la_sua_area_nelle_due_query(tmp_path: Path) -> None:
    cup = [f"CUP{i:02d}" for i in range(len(CASI))]
    localita = [
        (c, stato, regione, "P", "C", "001") for c, (stato, regione, _) in zip(cup, CASI) if stato is not None
    ]
    compose, mart = _esegui(tmp_path, localita, cup)

    attese = {c: area for c, (_, _, area) in zip(cup, CASI)}
    assert {c: area for c, (_, area) in compose.items()} == attese
    assert {r[0]: r[2] for r in mart} == attese

    # nessun CUP perso o duplicato, importi invariati
    assert len(compose) == len(cup)
    assert sum(r[3] for r in mart) == len(cup)
    assert sum(r[4] for r in mart) == pytest.approx(len(cup) * 1.0)
    assert sum(r[5] for r in mart) == pytest.approx(len(cup) * 0.5)


@pytest.mark.regression
@pytest.mark.parametrize(
    ("righe", "attesa"),
    [
        # stesso comune in piu' regioni: decide l'ordine alfabetico della regione
        (
            [
                ("ITALIA", "PUGLIA", "TUTTE", "TUTTI", "-1"),
                ("ITALIA", "BASILICATA", "TUTTE", "TUTTI", "-1"),
                ("ITALIA", "CALABRIA", "TUTTE", "TUTTI", "-1"),
            ],
            ("BASILICATA", "SUD"),
        ),
        # la riga italiana prevale su quelle estere
        (
            [
                ("FRANCIA", "TUTTE", "TUTTE", "A", "-1"),
                ("ITALIA", "SICILIA", "PALERMO", "PALERMO", "053"),
                ("SPAGNA", "TUTTE", "TUTTE", "B", "-1"),
            ],
            ("SICILIA", "ISOLE"),
        ),
        # solo localita' estere
        (
            [("FRANCIA", "TUTTE", "TUTTE", "TUTTI", "-1"), ("SPAGNA", "TUTTE", "TUTTE", "TUTTI", "-1")],
            ("TUTTE", "ESTERO"),
        ),
    ],
)
def test_cup_multiregione_non_dipende_dall_ordine(tmp_path: Path, righe: list[tuple], attesa: tuple) -> None:
    for i, ordine in enumerate(permutations(righe)):
        cartella = tmp_path / str(i)
        cartella.mkdir()
        compose, mart = _esegui(cartella, [("CUP", *r) for r in ordine], ["CUP"])
        assert compose == {"CUP": attesa}, f"compose, ordine {ordine}"
        assert [(r[1], r[2], r[3]) for r in mart] == [(*attesa, 1)], f"mart, ordine {ordine}"


@pytest.mark.regression
def test_le_due_query_hanno_la_stessa_logica() -> None:
    def blocchi(path: Path) -> list[str]:
        testo = re.sub(r"--[^\n]*", "", path.read_text(encoding="utf-8"))
        area = re.findall(r"CASE\s+WHEN l\.stato(?:(?!\bEND\b).)*END AS area", testo, flags=re.DOTALL)
        ordine = re.findall(r"PARTITION BY cup ORDER BY\s+CASE WHEN stato = 'ITALIA'.*?\) AS rn", testo, flags=re.DOTALL)
        assert len(area) == 1 and len(ordine) == 1, f"{path.name}: blocchi non trovati"
        return [" ".join(b.split()) for b in (area[0], ordine[0])]

    assert blocchi(COMPOSE_SQL) == blocchi(MART_SQL)
