# Sourced by the silver checks: sets CH_LOCAL to the clickhouse-local command, or fails.
# clickhouse-local where it is on PATH (the 9975's RPM), otherwise the multi-call binary's
# `clickhouse local` (Homebrew's cask installs only `clickhouse`). The 9975's version is the
# reference when two hosts' results differ.
if command -v clickhouse-local >/dev/null 2>&1; then
    CH_LOCAL=(clickhouse-local)
elif command -v clickhouse >/dev/null 2>&1; then
    CH_LOCAL=(clickhouse local)
else
    echo "needs clickhouse-local or clickhouse" >&2
    exit 1
fi
