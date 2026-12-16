# Ingest pipeline: turns a raw line like
#   "ERROR checkout-service: payment timeout"
# into log.level, service.name and message, and keeps the raw line in event.original.
resource "elasticstack_elasticsearch_ingest_pipeline" "logs" {
  name        = "lab-logs-parse"
  description = "Parse 'LEVEL service: message' lines into structured fields"

  processors = [
    jsonencode({ set = { field = "event.original", copy_from = "message" } }),
    jsonencode({
      grok = {
        field    = "event.original"
        patterns = ["%%{LOGLEVEL:log.level} %%{NOTSPACE:service.name}: %%{GREEDYDATA:message}"]
      }
    }),
    jsonencode({ uppercase = { field = "log.level" } }),
    jsonencode({ set = { field = "@timestamp", value = "{{{_ingest.timestamp}}}", override = false } }),
  ]

  # Lines that do not match the pattern are kept, with the reason recorded
  on_failure = [
    jsonencode({ set = { field = "error.message", value = "{{{_ingest.on_failure_message}}}" } }),
  ]
}
