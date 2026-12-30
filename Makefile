# Makefile for ionis-core
#
# Local development only - does not affect COPR/rpkg builds
#
# Usage:
#   make              # Show help
#   make build        # Process templates into build/
#   make install      # Install to system (requires sudo)
#   make test         # Run verification tests
#   make distclean    # Remove all build artifacts

SHELL := /bin/bash
.PHONY: help build install uninstall test test-adif-upgrade silver-check distclean

# Package metadata
NAME     := ionis-core
VERSION  := $(shell cat VERSION 2>/dev/null || echo "0.0.0")
PREFIX   := /usr
BINDIR   := $(PREFIX)/bin
DATADIR  := $(PREFIX)/share/$(NAME)/ddl
PKGDATADIR := $(PREFIX)/share/$(NAME)/data

# Build directory
BUILDDIR := build

# Source files
SCRIPTS  := src/ionis-db-init src/ionis-env
SCHEMAS  := $(wildcard src/*.sql)

# Default target
.DEFAULT_GOAL := help

help:
	@printf "\n"
	@printf "Package : $(NAME)\n"
	@printf "Version : $(VERSION)\n"
	@printf "\n"
	@printf "Usage: make [target]\n"
	@printf "\n"
	@printf "Targets:\n"
	@printf "  help       Show this help message\n"
	@printf "  build      Process templates into build/ directory\n"
	@printf "  install    Install to system (PREFIX=$(PREFIX), requires sudo)\n"
	@printf "  uninstall  Remove installed files (requires sudo)\n"
	@printf "  test       Run verification tests (requires ClickHouse)\n"
	@printf "  test-adif-upgrade  Prove the ADIF DDL upgrades an existing database (docker or podman)\n"
	@printf "  silver-check  The silver check suite on production, read-only (D14; TABLES=... for some)\n"
	@printf "  distclean  Remove all build artifacts\n"
	@printf "\n"
	@printf "Variables:\n"
	@printf "  PREFIX     Installation prefix (default: /usr)\n"
	@printf "  DESTDIR    Staging directory for packaging\n"
	@printf "\n"
	@printf "Examples:\n"
	@printf "  make build                    # Build templates\n"
	@printf "  sudo make install             # Install to /usr\n"
	@printf "  make PREFIX=/usr/local install # Install to /usr/local\n"
	@printf "  DESTDIR=/tmp/stage make install # Stage for packaging\n"

build: $(BUILDDIR)/.built

$(BUILDDIR)/.built: $(SCRIPTS) $(SCHEMAS) VERSION
	@printf "Building $(NAME) v$(VERSION)...\n"
	@mkdir -p $(BUILDDIR)/bin $(BUILDDIR)/ddl
	@# Process scripts
	@for script in $(SCRIPTS); do \
		name=$$(basename $$script); \
		sed -e 's|@PROGRAM@|$(NAME)|g' \
		    -e 's|@VERSION@|$(VERSION)|g' \
		    $$script > $(BUILDDIR)/bin/$$name; \
		chmod 755 $(BUILDDIR)/bin/$$name; \
		printf "  %-30s -> build/bin/%s\n" "$$script" "$$name"; \
	done
	@# Process SQL schemas
	@for sql in $(SCHEMAS); do \
		name=$$(basename $$sql); \
		sed -e 's|@PROGRAM@|$(NAME)|g' \
		    -e 's|@VERSION@|$(VERSION)|g' \
		    -e 's|@COPYRIGHT@|GPL-3.0-or-later|g' \
		    $$sql > $(BUILDDIR)/ddl/$$name; \
		printf "  %-30s -> build/ddl/%s\n" "$$sql" "$$name"; \
	done
	@touch $(BUILDDIR)/.built
	@printf "Build complete.\n"

install: build
	@printf "Installing to $(DESTDIR)$(PREFIX)...\n"
	install -d $(DESTDIR)$(BINDIR)
	install -d $(DESTDIR)$(DATADIR)
	install -d $(DESTDIR)$(PKGDATADIR)
	install -m 755 $(BUILDDIR)/bin/* $(DESTDIR)$(BINDIR)/
	install -m 644 $(BUILDDIR)/ddl/*.sql $(DESTDIR)$(DATADIR)/
	install -m 644 data/*.tsv $(DESTDIR)$(PKGDATADIR)/
	@printf "Installed:\n"
	@printf "  Scripts: $(DESTDIR)$(BINDIR)/ionis-*\n"
	@printf "  Schemas: $(DESTDIR)$(DATADIR)/*.sql\n"
	@printf "  Data:    $(DESTDIR)$(PKGDATADIR)/*.tsv\n"

uninstall:
	@printf "Uninstalling from $(DESTDIR)$(PREFIX)...\n"
	rm -f $(DESTDIR)$(BINDIR)/ionis-db-init
	rm -f $(DESTDIR)$(BINDIR)/ionis-env
	rm -rf $(DESTDIR)$(PREFIX)/share/$(NAME)
	@printf "Uninstall complete.\n"

# Prove the generated ADIF DDL upgrades an existing database (needs docker or podman; downloads ADIF's
# pinned zips once). See the script's header.
silver-check:
	@bash scripts/silver-checks/production/run.sh $(TABLES)

test-adif-upgrade:
	@python3 scripts/test-adif-tier-upgrade.py

test: build
	@printf "Running tests for $(NAME) v$(VERSION)...\n"
	@printf "\n"
	@# Test 1: Check build outputs exist
	@printf "[TEST] Build outputs exist... "
	@test -f $(BUILDDIR)/bin/ionis-db-init && \
	 test -f $(BUILDDIR)/bin/ionis-env && \
	 test -f $(BUILDDIR)/ddl/01-wspr_schema_v2.sql && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 2: Check version substitution
	@printf "[TEST] Version substitution... "
	@grep -q 'VERSION="$(VERSION)"' $(BUILDDIR)/bin/ionis-db-init && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 3: Check program name substitution
	@printf "[TEST] Program name substitution... "
	@grep -q 'PROGRAM="$(NAME)"' $(BUILDDIR)/bin/ionis-db-init && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 4: Check DDL path substitution
	@printf "[TEST] DDL path in scripts... "
	@grep -q '/usr/share/$(NAME)/ddl' $(BUILDDIR)/bin/ionis-db-init && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 5: Check scripts are executable
	@printf "[TEST] Scripts are executable... "
	@test -x $(BUILDDIR)/bin/ionis-db-init && \
	 test -x $(BUILDDIR)/bin/ionis-env && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 6: Check SQL files have no unsubstituted placeholders
	@printf "[TEST] No unsubstituted placeholders in SQL... "
	@! grep -q '@[A-Z_]*@' $(BUILDDIR)/ddl/*.sql && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 7: Syntax check scripts (bash -n)
	@printf "[TEST] Script syntax valid... "
	@bash -n $(BUILDDIR)/bin/ionis-db-init && \
	 bash -n $(BUILDDIR)/bin/ionis-env && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 8: the silver coverage ledger on its fixtures (docs/spec/tests/coverage)
	@printf "[TEST] Silver coverage ledger fixtures... "
	@{ python3 docs/spec/coverage.py --dir docs/spec/tests/coverage > $(BUILDDIR)/coverage-fixture.txt; test $$? -eq 1; } && \
	 diff -q $(BUILDDIR)/coverage-fixture.txt docs/spec/tests/coverage/expected.txt >/dev/null && \
	 python3 docs/spec/coverage.py --dir docs/spec/tests/coverage-clean >/dev/null && \
	 { python3 docs/spec/coverage.py --dir docs/spec/tests/no-such-dir >/dev/null 2>&1; test $$? -eq 2; } && \
	 printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 9: every silver rule has its known-answer cases (docs/spec/tests/silver)
	@printf "[TEST] Silver rule cases... "
	@python3 docs/spec/cases.py >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 10: the path geometry and solar features on their known answers (docs/spec/GEOMETRY.md)
	@printf "[TEST] Geometry known answers... "
	@python3 docs/spec/geometry.py --check >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 11: the ionis_geo_ SQL functions in clickhouse-local, against the known answers and geometry.py
	@printf "[TEST] Geometry SQL functions... "
	@bash scripts/silver-checks/geometry_check.sh >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 12: the silver build SQL on its known-answer cases, in clickhouse-local (scripts/silver-checks/run_cases.py)
	@printf "[TEST] Silver build SQL on its cases... "
	@out=$$(bash scripts/silver-checks/run_cases.sh 2>&1) && printf "PASS\n" || { printf "FAIL\n%s\n" "$$out"; exit 1; }; \
	  printf "%s\n" "$$out" | grep -E '^(skipped|silver cases)' | sed 's/^/       /'
	@# Test 13: src/'s silver DDL is its scripts/silver/<table>/ddl.sql with the production database written in
	@printf "[TEST] Silver DDL in src/ matches its build SQL... "
	@python3 scripts/silver/gen_src_ddl.py --check >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 14: every LAKE and VALIDATION requirement is in the verification matrix once, with honest status
	@printf "[TEST] Verification matrix covers every requirement... "
	@python3 docs/spec/verification.py >/dev/null 2>&1 && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 15: when the production runner treats a published year as final (its settling window), in clickhouse-local
	@printf "[TEST] Silver year finality... "
	@bash scripts/silver-checks/year_final_check.sh >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 16: no script reads the old 3-hourly solar columns through solar.silver (now solar.silver_v1, D9)
	@printf "[TEST] No old solar.silver columns read... "
	@bash scripts/silver-checks/old_solar_columns.sh --self-test >/dev/null && bash scripts/silver-checks/old_solar_columns.sh >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 17: station.site's evidence, build and codes together, version 1 then a seeded version 2, in clickhouse-local
	@printf "[TEST] Registry evidence to tx_code and rx_code... "
	@bash scripts/silver-checks/registry_codes_check.sh >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 18: the trial queries refuse days outside their split before reading a row, in clickhouse-local
	@printf "[TEST] Trial queries refuse days outside the split... "
	@bash scripts/silver-checks/split_guard_check.sh >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@# Test 19: which balloon list version the runner freezes: by version, the next only, the previous counts kept, in clickhouse-local
	@printf "[TEST] Balloon list versions... "
	@bash scripts/silver-checks/balloon_version_check.sh >/dev/null && printf "PASS\n" || { printf "FAIL\n"; exit 1; }
	@printf "\nAll tests passed.\n"

distclean:
	@printf "Cleaning build artifacts...\n"
	rm -rf $(BUILDDIR)
	@printf "Clean complete.\n"
