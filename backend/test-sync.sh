#!/usr/bin/env bash
set -euo pipefail

# Quick end-to-end test simulating a Garmin Forerunner 255 sync payload.
# Usage:
#   ./test-sync.sh https://your-worker.workers.dev/thoughts YOUR_API_KEY

WEBHOOK_URL="${1:?Usage: ./test-sync.sh <WEBHOOK_URL> <API_KEY>}"
API_KEY="${2:?Usage: ./test-sync.sh <WEBHOOK_URL> <API_KEY>}"
NOW_SEC=$(date +%s)

curl -sS -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d "{
    \"device\": \"Garmin Forerunner 255\",
    \"tzOffsetSec\": 7200,
    \"thoughts\": [
      {
        \"id\": \"test_1\",
        \"ts\": $((NOW_SEC - 3600)),
        \"mode\": \"quick\",
        \"category\": \"To-do\",
        \"hints\": [\"call\", \"Mom\"],
        \"text\": \"\"
      },
      {
        \"id\": \"test_2\",
        \"ts\": $((NOW_SEC - 1800)),
        \"mode\": \"quick\",
        \"category\": \"Idea\",
        \"hints\": [\"app\"],
        \"text\": \"WATCH NOTES\"
      },
      {
        \"id\": \"test_3\",
        \"ts\": $NOW_SEC,
        \"mode\": \"quick\",
        \"category\": \"Health\",
        \"hints\": [],
        \"text\": \"\"
      }
    ]
  }" | python3 -m json.tool
