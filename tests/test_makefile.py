"""Regression test: `make run/<slug>` accetta tutte le fasi.

Il toolkit rifiuta `--step` insieme a `--config` per le fasi singole
(`--step requires --batch`): il target deve passare da un batch di un elemento.
"""

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]


@pytest.mark.regression
@pytest.mark.skipif(shutil.which("make") is None, reason="make non disponibile")
@pytest.mark.parametrize("step", ["raw", "clean", "mart", "all"])
def test_run_slug_usa_un_batch(step: str) -> None:
    out = subprocess.run(
        ["make", "-n", "run/opencup-fonti", f"STEP={step}"],
        cwd=REPO_ROOT, capture_output=True, text=True, check=True,
    ).stdout
    assert "support/opencup-fonti/dataset.yml" in out
    assert f'run --batch ".tmp/run-opencup-fonti.txt" --step {step}' in out
    assert "--config" not in out
