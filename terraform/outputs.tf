output "ilm_policy" {
  description = "ILM policy applied to lab-logs data streams"
  value       = elasticstack_elasticsearch_index_lifecycle.logs.name
}

output "index_template" {
  description = "Index template that creates lab-logs-* data streams"
  value       = elasticstack_elasticsearch_index_template.logs.name
}

output "ingest_pipeline" {
  description = "Default ingest pipeline for lab-logs-*"
  value       = elasticstack_elasticsearch_ingest_pipeline.logs.name
}

output "kibana_space" {
  description = "Kibana space with the managed objects"
  value       = elasticstack_kibana_space.lab.space_id
}

output "alerting_rule_id" {
  description = "ID of the error spike rule"
  value       = elasticstack_kibana_alerting_rule.error_spike.rule_id
}
