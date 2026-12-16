# Unit tests: run "terraform test" in ./terraform.
# A mocked provider means no Elasticsearch or Kibana is needed; only the plan is checked.
mock_provider "elasticstack" {}

run "defaults_produce_a_valid_plan" {
  command = plan

  assert {
    condition     = one(flatten([elasticstack_elasticsearch_index_lifecycle.logs.delete])).min_age == "7d"
    error_message = "Default retention should delete indices after 7 days"
  }

  assert {
    condition     = elasticstack_elasticsearch_index_template.logs.index_patterns == toset(["lab-logs-*"])
    error_message = "Index template must match lab-logs-*"
  }
}

run "retention_flows_into_ilm" {
  command = plan

  variables {
    log_retention_days = 30
  }

  assert {
    condition     = one(flatten([elasticstack_elasticsearch_index_lifecycle.logs.delete])).min_age == "30d"
    error_message = "log_retention_days should set the ILM delete phase"
  }
}

run "settings_wire_ilm_and_pipeline" {
  command = plan

  assert {
    condition     = jsondecode(one(flatten([elasticstack_elasticsearch_component_template.logs_settings.template])).settings)["index.default_pipeline"] == "lab-logs-parse"
    error_message = "lab-logs-* must use the parsing pipeline by default"
  }

  assert {
    condition     = jsondecode(one(flatten([elasticstack_elasticsearch_component_template.logs_settings.template])).settings)["index.lifecycle.name"] == "lab-logs"
    error_message = "lab-logs-* must use the lab-logs ILM policy"
  }
}

run "rejects_zero_retention" {
  command = plan

  variables {
    log_retention_days = 0
  }

  expect_failures = [var.log_retention_days]
}

run "rejects_bad_rollover_size" {
  command = plan

  variables {
    rollover_max_size = "lots"
  }

  expect_failures = [var.rollover_max_size]
}
