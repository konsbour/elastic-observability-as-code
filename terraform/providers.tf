# One provider talks to both Elasticsearch and Kibana APIs.
# The lab runs without security; with security on, add username/password or api_key here
# (read from environment variables, never hard-coded).
provider "elasticstack" {
  elasticsearch {
    endpoints = [var.elasticsearch_url]
  }
  kibana {
    endpoints = [var.kibana_url]
  }
}
