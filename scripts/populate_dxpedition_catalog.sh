#!/bin/bash
# ==============================================================================
# populate_dxpedition_catalog.sh — GDXF Mega DXpeditions Honor Roll
# ==============================================================================
#
# Loads the static dxpedition catalog from a TSV file into dxpedition.catalog:
# 346 operations from the GDXF Mega DXpeditions Honor Roll, one row per
# callsign (398 rows), with entity, approximate grid, year, QSO count and
# operating window.
#
# The catalog is curated reference data — grids are entity-level approximations
# assigned manually, dates were parsed from GDXF free-text. An operation GDXF
# lists under several calls ("3D22, 3D2V") has one row per call, each with the
# operation's window and QSO total; an operation is (entity, start_ts).
#
# Prerequisites:
#   - dxpedition.catalog table exists (19-dxpedition_synthesis.sql)
#   - dxpedition-catalog.tsv data file in ../data/ (RPM) or ../data/ (git)
#
# Expected result: 398 rows, 346 operations
#
# Usage:
#   bash populate_dxpedition_catalog.sh
#   CH_HOST=clickhouse.example bash populate_dxpedition_catalog.sh
#
# ==============================================================================
set -e

# Site configuration and shared defaults. Sourced rather than redeclared: this line
# used to be a hardcoded CH_HOST default in each of sixteen scripts, so one
# host's address was the shipped default sixteen times over and a site had sixteen
# places to change it. ionis-env reads /etc/ionis-core/ionis-core.conf first, so a
# site sets it once. An explicit CH_HOST in the environment still wins.
# shellcheck source=/dev/null
[ -r /usr/bin/ionis-env ] && . /usr/bin/ionis-env
CH_HOST="${CH_HOST:-localhost}"
# Operations, not rows: an operation under several calls has a row per call, so a
# truncated file could still reach a row count while missing operations.
MIN_EXPECTED_OPERATIONS=300

START_TIME=$(date +%s)
SCRIPT_DIR="$(dirname "$0")"

echo "============================================================"
echo "Populating dxpedition.catalog"
echo "============================================================"
echo "Host:           ${CH_HOST}"
echo "============================================================"
echo ""

# --------------------------------------------------------------------------
# Create table if not exists (ddl/ = RPM, src/ = git repo)
# --------------------------------------------------------------------------
DDL_FILE="19-dxpedition_synthesis.sql"
if [ -f "$SCRIPT_DIR/../ddl/$DDL_FILE" ]; then
    clickhouse-client --host "$CH_HOST" --multiquery < "$SCRIPT_DIR/../ddl/$DDL_FILE" 2>/dev/null || true
elif [ -f "$SCRIPT_DIR/../src/$DDL_FILE" ]; then
    clickhouse-client --host "$CH_HOST" --multiquery < "$SCRIPT_DIR/../src/$DDL_FILE" 2>/dev/null || true
fi

# --------------------------------------------------------------------------
# Locate data file (data/ works for both RPM and git)
# --------------------------------------------------------------------------
DATA_FILE=""
if [ -f "$SCRIPT_DIR/../data/dxpedition-catalog.tsv" ]; then
    DATA_FILE="$SCRIPT_DIR/../data/dxpedition-catalog.tsv"
else
    echo "ERROR: dxpedition-catalog.tsv not found in $SCRIPT_DIR/../data/"
    exit 1
fi
echo "Data file:      ${DATA_FILE}"
echo ""

# --------------------------------------------------------------------------
# Truncate for idempotent re-run
# --------------------------------------------------------------------------
echo "Truncating dxpedition.catalog..."
clickhouse-client --host "$CH_HOST" --query \
    "TRUNCATE TABLE IF EXISTS dxpedition.catalog"
echo ""

# --------------------------------------------------------------------------
# Load TSV (skip header line)
# --------------------------------------------------------------------------
echo "Loading catalog from TSV..."
T0=$(date +%s)

clickhouse-client --host "$CH_HOST" --query \
    "INSERT INTO dxpedition.catalog FORMAT TabSeparatedWithNames" \
    < "$DATA_FILE"

T1=$(date +%s)
echo "  Done ($((T1 - T0))s)"
echo ""

# --------------------------------------------------------------------------
# SAFEGUARD: Post-population assertion
# --------------------------------------------------------------------------
FINAL_COUNT=$(clickhouse-client --host "$CH_HOST" --query \
    "SELECT count() FROM dxpedition.catalog")
OPERATIONS=$(clickhouse-client --host "$CH_HOST" --query \
    "SELECT uniqExact(entity, start_ts) FROM dxpedition.catalog")
NOT_A_CALL=$(clickhouse-client --host "$CH_HOST" --query \
    "SELECT countIf(NOT match(callsign, '^[A-Z0-9/]+\$')) FROM dxpedition.catalog")

if [ "$OPERATIONS" -lt "$MIN_EXPECTED_OPERATIONS" ] || [ "$NOT_A_CALL" -ne 0 ]; then
    echo "============================================================"
    echo "ASSERTION FAILED"
    echo "============================================================"
    echo "dxpedition.catalog has ${OPERATIONS} operations in ${FINAL_COUNT} rows (minimum: ${MIN_EXPECTED_OPERATIONS} operations)"
    echo "and ${NOT_A_CALL} rows that are not one callsign (expected 0)"
    echo ""
    echo "Check that dxpedition-catalog.tsv is present and not corrupt."
    echo "============================================================"
    exit 1
fi

UNIQUE_ENTITIES=$(clickhouse-client --host "$CH_HOST" --query \
    "SELECT uniqExact(entity) FROM dxpedition.catalog")
YEAR_RANGE=$(clickhouse-client --host "$CH_HOST" --query \
    "SELECT concat(toString(min(year)), '-', toString(max(year))) FROM dxpedition.catalog")

END_TIME=$(date +%s)
WALL=$(( END_TIME - START_TIME ))

echo "============================================================"
echo "Population Complete — DXpedition Catalog"
echo "============================================================"
echo "Total rows:         ${FINAL_COUNT}"
echo "Unique entities:    ${UNIQUE_ENTITIES}"
echo "Operations:         ${OPERATIONS}"
echo "Year range:         ${YEAR_RANGE}"
echo "Wall time:          ${WALL}s"
echo "============================================================"
echo ""
echo "Next: run populate_dxpedition_paths.sh to cross-reference"
echo "catalog with RBN spots and generate signatures."
echo "============================================================"
