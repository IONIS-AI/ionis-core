#!/usr/bin/env python3
"""Write each silver table's DDL into src/, so ionis-db-init creates it.

The build SQL in scripts/silver/<table>/ddl.sql takes its database as a parameter ({db:Identifier}), so
the same file builds a staging database and a test. ionis-db-init runs src/*.sql as plain SQL and fills
in no parameter, so this writes a copy of each ddl.sql with the production database written in.

  gen_src_ddl.py           write the copies
  gen_src_ddl.py --check   exit 1 if a copy is missing or differs from its ddl.sql (make test)
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# source folder, production database, src/ file, in the build order (scripts/silver/build_production.sh)
TABLES = [
    ("data_mgmt.gap_register", "data_mgmt", "60-silver_gap_register.sql"),
    ("wspr.balloon_list", "wspr", "61-silver_balloon_list.sql"),
    ("wspr.wsprdaemon_silver", "wspr", "62-silver_wsprdaemon.sql"),
    ("wspr.wsprdaemon_noise_silver", "wspr", "63-silver_wsprdaemon_noise.sql"),
    ("wspr.silver", "wspr", "64-silver_wspr.sql"),
    ("wspr.wsprdaemon_link", "wspr", "65-silver_wsprdaemon_link.sql"),
    ("wspr.path_geometry", "wspr", "67-silver_path_geometry.sql"),
    ("station.site", "station", "66-silver_station.sql"),
    ("solar.silver", "solar", "68-silver_solar.sql"),
    ("wspr.transmission_evidence", "wspr", "69-silver_transmission_evidence.sql"),
]


def render(folder, db):
    ddl = (ROOT / "scripts/silver" / folder / "ddl.sql").read_text()
    if "{db:Identifier}" not in ddl:
        sys.exit(f"{folder}/ddl.sql names no {{db:Identifier}}")
    head = (f"-- Generated from scripts/silver/{folder}/ddl.sql by scripts/silver/gen_src_ddl.py: edit that\n"
            f"-- file, then run the generator. make test checks this copy matches it.\n"
            f"CREATE DATABASE IF NOT EXISTS {db};\n\n")
    return head + ddl.replace("{db:Identifier}", db)


def main():
    check = sys.argv[1:] == ["--check"]
    if sys.argv[1:] not in ([], ["--check"]):
        sys.exit(__doc__)
    bad = []
    for folder, db, name in TABLES:
        path, want = ROOT / "src" / name, render(folder, db)
        if check:
            if not path.exists() or path.read_text() != want:
                bad.append(f"src/{name} differs from scripts/silver/{folder}/ddl.sql: run scripts/silver/gen_src_ddl.py")
        else:
            path.write_text(want)
    for m in bad:
        print(m)
    if check:
        print(f"silver DDL in src/: {len(TABLES) - len(bad)} of {len(TABLES)} match")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
