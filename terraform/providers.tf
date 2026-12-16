# One provider talks to both Elasticsearch and Kibana APIs.
# Credentials are NOT in the code: the provider reads ELASTICSEARCH_USERNAME / ELASTICSEARCH_PASSWORD
# and KIBANA_USERNAME / KIBANA_PASSWORD from the environment (see README).
provider "elasticstack" {
  elasticsearch {
    endpoints = [var.elasticsearch_url]
  }
  kibana {
    endpoints = [var.kibana_url]
  }
}
