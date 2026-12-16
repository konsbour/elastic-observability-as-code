# Mappings and settings live in reusable component templates;
# the index template combines them and turns lab-logs-* into data streams.

resource "elasticstack_elasticsearch_component_template" "logs_mappings" {
  name = "lab-logs-mappings"

  template {
    mappings = jsonencode({
      properties = {
        "@timestamp" = { type = "date" }
        message      = { type = "text" }
        log          = { properties = { level = { type = "keyword" } } }
        service      = { properties = { name = { type = "keyword" } } }
        event        = { properties = { original = { type = "keyword", index = false, doc_values = false } } }
        error        = { properties = { message = { type = "text" } } }
      }
    })
  }
}

resource "elasticstack_elasticsearch_component_template" "logs_settings" {
  name = "lab-logs-settings"

  template {
    settings = jsonencode({
      "index.lifecycle.name"     = elasticstack_elasticsearch_index_lifecycle.logs.name
      "index.default_pipeline"   = elasticstack_elasticsearch_ingest_pipeline.logs.name
      "index.number_of_replicas" = 0 # single-node lab
    })
  }
}

resource "elasticstack_elasticsearch_index_template" "logs" {
  name           = "lab-logs"
  index_patterns = ["lab-logs-*"]
  priority       = 200
  composed_of = [
    elasticstack_elasticsearch_component_template.logs_mappings.name,
    elasticstack_elasticsearch_component_template.logs_settings.name,
  ]

  data_stream {}
}
