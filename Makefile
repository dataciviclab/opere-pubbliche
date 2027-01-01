# Opere Pubbliche Intelligence — Makefile
# Interfaccia canonica: support -> datasets -> compose, batch e fasi.
TOOLKIT = toolkit
PYTHON ?= python3

# Abilita source type `script` del toolkit (download OpenCUP, SILOS)
export TOOLKIT_ALLOW_SCRIPT_SOURCE ?= 1

STEP ?= all

# --- Dataset del repo -------------------------------------------------------
SUPPORT  := $(shell find support -name dataset.yml 2>/dev/null | sort)
DATASETS := $(shell find datasets -name dataset.yml 2>/dev/null | sort)
COMPOSE  := $(shell find compose -name dataset.yml 2>/dev/null | sort)

SUPPORT_BATCH  := .tmp/support.txt
DATASETS_BATCH := .tmp/datasets.txt
COMPOSE_BATCH  := .tmp/compose.txt
CHECK_BATCH    := .tmp/check.txt

config_for = $(firstword $(wildcard datasets/$(1)/dataset.yml support/$(1)/dataset.yml compose/$(1)/dataset.yml))

.PHONY: run run-all run-support run-datasets run-compose run-batch run-raw run-clean run-mart \
        batch-all run/% status/% check test clean clean-runs registry registry-write help FORCE

FORCE:

$(SUPPORT_BATCH): FORCE
	@mkdir -p .tmp
	@printf '%s\n' $(SUPPORT) > $@

$(DATASETS_BATCH): FORCE
	@mkdir -p .tmp
	@printf '%s\n' $(DATASETS) > $@

$(COMPOSE_BATCH): FORCE
	@mkdir -p .tmp
	@printf '%s\n' $(COMPOSE) > $@

$(CHECK_BATCH): FORCE
	@mkdir -p .tmp
	@printf '%s\n' $(SUPPORT) $(DATASETS) $(COMPOSE) > $@

# --- Esecuzione completa (support -> datasets -> compose) -------------------

run: run-all
run-all: run-support run-datasets run-compose

run-support: $(SUPPORT_BATCH)
	@if [ -s $(SUPPORT_BATCH) ]; then $(TOOLKIT) run --batch $(SUPPORT_BATCH) --step $(STEP); fi

run-datasets: $(DATASETS_BATCH)
	@if [ -s $(DATASETS_BATCH) ]; then $(TOOLKIT) run --batch $(DATASETS_BATCH) --step $(STEP); fi

run-compose: $(COMPOSE_BATCH)
	@if [ -s $(COMPOSE_BATCH) ]; then $(TOOLKIT) run --batch $(COMPOSE_BATCH) --step $(STEP); fi

# --- Fasi (usano gli input del layer in locale) -----------------------------

run-raw: $(SUPPORT_BATCH) $(DATASETS_BATCH)
	@if [ -s $(SUPPORT_BATCH) ]; then $(TOOLKIT) run --batch $(SUPPORT_BATCH) --step raw; fi
	@if [ -s $(DATASETS_BATCH) ]; then $(TOOLKIT) run --batch $(DATASETS_BATCH) --step raw; fi

run-clean: $(SUPPORT_BATCH) $(DATASETS_BATCH) $(COMPOSE_BATCH)
	@if [ -s $(SUPPORT_BATCH) ]; then $(TOOLKIT) run --batch $(SUPPORT_BATCH) --step clean; fi
	@if [ -s $(DATASETS_BATCH) ]; then $(TOOLKIT) run --batch $(DATASETS_BATCH) --step clean; fi
	@if [ -s $(COMPOSE_BATCH) ]; then $(TOOLKIT) run --batch $(COMPOSE_BATCH) --step clean; fi

run-mart: $(SUPPORT_BATCH) $(DATASETS_BATCH) $(COMPOSE_BATCH)
	@if [ -s $(SUPPORT_BATCH) ]; then $(TOOLKIT) run --batch $(SUPPORT_BATCH) --step mart; fi
	@if [ -s $(DATASETS_BATCH) ]; then $(TOOLKIT) run --batch $(DATASETS_BATCH) --step mart; fi
	@if [ -s $(COMPOSE_BATCH) ]; then $(TOOLKIT) run --batch $(COMPOSE_BATCH) --step mart; fi

# --- Batch selettivo (batch.txt generato da detect-changed-datasets / batch-all)

batch-all:
	@find support datasets compose -name dataset.yml 2>/dev/null | sort > batch.txt
	@echo "📦 $$(grep -c . batch.txt) dataset in batch.txt"

run-batch:
	@if [ ! -s batch.txt ]; then \
		echo "Nessun dataset da processare"; \
	elif grep -q '^support/' batch.txt; then \
		echo "Support nel batch: rieseguo la pipeline completa"; \
		$(MAKE) run-all; \
	else \
		mkdir -p .tmp; \
		: > .tmp/batch.txt; \
		for f in $(DATASETS) $(COMPOSE); do \
			grep -qxF "$$f" batch.txt && echo "$$f" >> .tmp/batch.txt; \
		done; \
		if grep -qE '^datasets/(opencup-progetti|silos-infrastrutture)/dataset.yml$$' batch.txt; then \
			grep -qxF 'compose/op-cup-lab/dataset.yml' .tmp/batch.txt || echo 'compose/op-cup-lab/dataset.yml' >> .tmp/batch.txt; \
		fi; \
		if [ -s .tmp/batch.txt ]; then \
			$(TOOLKIT) run --batch .tmp/batch.txt --step $(STEP); \
		else \
			echo "Nessun dataset da processare"; \
		fi; \
	fi

# --- Singolo dataset ---------------------------------------------------------

run/% run-%:
	@cfg="$(call config_for,$*)"; \
	test -n "$$cfg" || { echo "❌ Dataset '$*' non trovato"; exit 1; }; \
	mkdir -p .tmp; printf '%s\n' "$$cfg" > ".tmp/run-$*.txt"; \
	$(TOOLKIT) run --batch ".tmp/run-$*.txt" --step $(STEP)

status/% status-%:
	@cfg="$(call config_for,$*)"; \
	test -n "$$cfg" || { echo "❌ Dataset '$*' non trovato"; exit 1; }; \
	$(TOOLKIT) inspect runs --config "$$cfg"

# --- Validazione config ------------------------------------------------------

check: $(CHECK_BATCH)
	@$(TOOLKIT) run preflight --batch $(CHECK_BATCH)

# --- Test --------------------------------------------------------------------

test:
	$(PYTHON) -m pytest tests/ -v

# --- Registry ----------------------------------------------------------------

registry:
	$(TOOLKIT) registry build --prefix opere_pubbliche

registry-write:
	$(TOOLKIT) registry build --prefix opere_pubbliche --write

# --- Pulizia -----------------------------------------------------------------

clean:
	rm -rf out/data/_runs out/data/probe out/data/raw out/data/clean out/data/mart out/data/cross .tmp/ batch.txt

clean-runs:
	rm -rf out/data/_runs/

help:
	@grep -E '^[a-zA-Z_%/-]+:' Makefile | sort
