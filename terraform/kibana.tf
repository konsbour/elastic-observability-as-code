resource "elasticstack_kibana_space" "lab" {
  space_id    = var.space_id
  name        = "Observability lab"
  description = "Data views, connector and alerting rule managed by Terraform"
}

resource "elasticstack_kibana_data_view" "logs" {
  space_id = elasticstack_kibana_space.lab.space_id
  data_view = {
    name            = "Lab logs"
    title           = "lab-logs-*"
    time_field_name = "@timestamp"
  }
}

resource "elasticstack_kibana_data_view" "apm_traces" {
  space_id = elasticstack_kibana_space.lab.space_id
  data_view = {
    name            = "APM traces"
    title           = "traces-apm*"
    time_field_name = "@timestamp"
  }
}
