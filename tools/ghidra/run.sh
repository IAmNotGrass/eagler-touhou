#!/bin/sh
# tools/ghidra/run.sh <project> <program> <Script.java> <out.txt> [args...]
# Projects live in work/ghidra-runtime (module images in work/modules-relocated);
# game.exe is in the older work/ghidra/th175 project (use project "../ghidra/th175").
root=$(cd "$(dirname "$0")/../.." && pwd)
project=$1; program=$2; script=$3; shift 3
dir=$root/work/ghidra-runtime
case $project in ../*) dir=$root/work/$(dirname "${project#../}"); project=$(basename "$project");; esac
exec /opt/ghidra/support/analyzeHeadless "$dir" "$project" -process "$program" -noanalysis -readOnly \
  -scriptPath "$root/tools/ghidra" -postScript "$script" "$@" > "${TMPDIR:-/tmp}/th175-ghidra.log" 2>&1
