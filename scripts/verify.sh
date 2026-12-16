#!/usr/bin/env bash
# Checks that what Terraform created actually works end to end:
# templates and ILM exist, the pipeline parses log lines, a data stream is
# created with the right policy, and Kibana has the data views and the rule.
set -euo pipefail

ES="${ES_URL:-http://localhost:9200}"
KIBANA="${KIBANA_URL:-http://localhost:5601}"
SPACE="${SPACE_ID:-observability-lab}"
AUTH="${ELASTICSEARCH_USERNAME:-elastic}:${ELASTICSEARCH_PASSWORD:-lab-elastic-pw}"
curl() { command curl -s -u "$AUTH" "$@"; }
failed=0

report() { # $1 = description, $2 = 0 ok / 1 failed
  if [[ "$2" -eq 0 ]]; then printf '  [OK]   %s\n' "$1"; else printf '  [FAIL] %s\n' "$1"; failed=1; fi
}
expect() { # $1 = description, $2 = text to find, $3 = response body
  if grep -q -- "$2" <<< "$3"; then report "$1" 0; else report "$1" 1; fi
}

echo "Elasticsearch objects"
expect "ILM policy lab-logs exists"          '"lab-logs"'            "$(curl "$ES/_ilm/policy/lab-logs")"
expect "Index template lab-logs exists"      '"name":"lab-logs"'     "$(curl "$ES/_index_template/lab-logs")"
expect "Ingest pipeline lab-logs-parse exists" '"lab-logs-parse"'    "$(curl "$ES/_ingest/pipeline/lab-logs-parse")"

echo
echo "Pipeline parses a log line"
sim=$(curl -H 'Content-Type: application/json' -X POST "$ES/_ingest/pipeline/lab-logs-parse/_simulate" \
  -d '{"docs":[{"_source":{"message":"error checkout-service: payment timeout"}}]}')
expect "log.level = ERROR (uppercased)"      '"level":"ERROR"'                  "$sim"
expect "service.name = checkout-service"     '"name":"checkout-service"'        "$sim"
expect "message = payment timeout"           '"message":"payment timeout"'      "$sim"
expect "raw line kept in event.original"     '"original":"error checkout-service' "$sim"

echo
echo "Data stream with ILM"
for i in $(seq 1 25); do
  level=INFO; [[ $((i % 5)) -eq 0 ]] && level=ERROR
  curl -o /dev/null -H 'Content-Type: application/json' -X POST "$ES/lab-logs-app/_doc" \
    -d "{\"message\":\"$level order-service: request $i handled\"}"
done
curl -o /dev/null -X POST "$ES/lab-logs-app/_refresh"
ds=$(curl "$ES/_data_stream/lab-logs-app")
expect "lab-logs-app is a data stream"       '"name":"lab-logs-app"'   "$ds"
expect "data stream uses the lab-logs policy" '"ilm_policy":"lab-logs"' "$ds"
errors=$(curl -H 'Content-Type: application/json' "$ES/lab-logs-app/_count" \
  -d '{"query":{"term":{"log.level":"ERROR"}}}' | grep -o '"count":[0-9]*' | cut -d: -f2)
if [[ "${errors:-0}" -eq 5 ]]; then report "5 ERROR documents searchable by log.level" 0; else report "ERROR documents: ${errors:-0} (expected 5)" 1; fi

echo
echo "Kibana objects in space '$SPACE'"
expect "Space exists"                        "\"id\":\"$SPACE\""      "$(curl "$KIBANA/api/spaces/space/$SPACE")"
views=$(curl "$KIBANA/s/$SPACE/api/data_views")
expect "Data view 'Lab logs'"                '"name":"Lab logs"'     "$views"
expect "Data view 'APM traces'"              '"name":"APM traces"'   "$views"
expect "Alerting rule 'Error spike in lab logs'" '"name":"Error spike in lab logs"' \
  "$(curl "$KIBANA/s/$SPACE/api/alerting/rules/_find?search_fields=name&search=Error")"

# The test data stream uses the lab-logs index template; Elasticsearch refuses to delete
# a template that a data stream still uses, so remove the test data unless asked to keep it
# (KEEP_TEST_DATA=1 to look at the documents in Kibana).
if [[ "${KEEP_TEST_DATA:-0}" != "1" ]]; then
  curl -o /dev/null -X DELETE "$ES/_data_stream/lab-logs-app"
  echo
  echo "Test data stream lab-logs-app deleted (set KEEP_TEST_DATA=1 to keep it)."
fi

echo
if [[ "$failed" -eq 0 ]]; then echo "All checks passed."; else echo "Some checks failed."; fi
exit "$failed"
