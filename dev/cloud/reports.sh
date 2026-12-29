#!/bin/zsh
# The crash reports players sent. Usage: dev/cloud/reports.sh            the last 30, and how many of each kind
#                                        dev/cloud/reports.sh CODE       one of them, with its log
# --local as the last word reads the test server on this computer instead.
cd ${0:A:h:h:h}/server; export PATH=~/Games/tools/node/bin:$PATH; W=~/Games/tools/cloud/node_modules/.bin/wrangler; where=--remote; [[ ${@[-1]} != --local ]] || where=--local
ask() { $W d1 execute october-hunters $where --json --command "$1" 2>/dev/null | python3 -c 'import json,sys
for r in json.load(sys.stdin)[0]["results"]: print("\n".join(str(v) for v in r.values()) if len(r)==2 else "  ".join(str(v) for v in r.values()))' }
if [[ ${#1} == 5 ]]; then [[ $1 =~ ^[A-Z2-9]{5}$ ]] && ask "SELECT data, log FROM reports WHERE code='$1' ORDER BY id DESC LIMIT 1"; exit; fi
ask "SELECT count(*) n, ver, at, substr(os,1,12) o FROM reports GROUP BY ver, at, o ORDER BY n DESC LIMIT 20"; echo
ask "SELECT code, datetime(made,'unixepoch','+2 hours') t, ver, os, device, at FROM reports ORDER BY id DESC LIMIT 30"
