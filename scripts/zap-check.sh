#!/bin/bash
set -euo pipefail

ZAP_REPORT=$1

if [[ -z "$ZAP_REPORT" ]]; then
  echo "Usage: ./zap-check.sh <path-to-zap-report.json>"
  exit 1
fi

echo "========================================="
echo " Checking ZAP scan results"
echo " Report: $ZAP_REPORT"
echo "========================================="

# Count alerts by risk level
HIGH=$(python3 -c "
import json, sys
data = json.load(open('$ZAP_REPORT'))
alerts = [a for s in data.get('site', []) for a in s.get('alerts', [])]
print(len([a for a in alerts if a['riskcode'] == '3']))
")

MEDIUM=$(python3 -c "
import json
data = json.load(open('$ZAP_REPORT'))
alerts = [a for s in data.get('site', []) for a in s.get('alerts', [])]
print(len([a for a in alerts if a['riskcode'] == '2']))
")

LOW=$(python3 -c "
import json
data = json.load(open('$ZAP_REPORT'))
alerts = [a for s in data.get('site', []) for a in s.get('alerts', [])]
print(len([a for a in alerts if a['riskcode'] == '1']))
")

echo ""
echo "ZAP scan results:"
echo "  HIGH   : $HIGH"
echo "  MEDIUM : $MEDIUM"
echo "  LOW    : $LOW"
echo ""

# Fail pipeline on HIGH severity
if [[ "$HIGH" -gt 0 ]]; then
  echo "PIPELINE BLOCKED — $HIGH HIGH severity vulnerabilities found"
  echo "Review the ZAP report artifact before proceeding"
  exit 1
fi

# Warn on MEDIUM but don't block
if [[ "$MEDIUM" -gt 0 ]]; then
  echo "WARNING — $MEDIUM MEDIUM severity vulnerabilities found"
  echo "Consider reviewing before next release"
fi

echo "ZAP check passed — no HIGH severity vulnerabilities"
