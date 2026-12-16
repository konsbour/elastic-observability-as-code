# Where alerts go. The server-log connector writes to the Kibana log;
# in production this would be Slack, email, PagerDuty or a webhook.
resource "elasticstack_kibana_action_connector" "server_log" {
  name              = "Kibana server log (lab)"
  connector_type_id = ".server-log"
  space_id          = elasticstack_kibana_space.lab.space_id
}

# Elasticsearch query rule: every minute, count ERROR lines of the last 5 minutes.
resource "elasticstack_kibana_alerting_rule" "error_spike" {
  name         = "Error spike in lab logs"
  space_id     = elasticstack_kibana_space.lab.space_id
  consumer     = "stackAlerts"
  rule_type_id = ".es-query"
  interval     = "1m"
  enabled      = true
  tags         = ["terraform", "lab"]

  params = jsonencode({
    searchType          = "esQuery"
    esQuery             = jsonencode({ query = { match = { "log.level" = "ERROR" } } })
    index               = ["lab-logs-*"]
    timeField           = "@timestamp"
    size                = 100
    aggType             = "count"
    groupBy             = "all"
    threshold           = [var.error_threshold]
    thresholdComparator = ">"
    timeWindowSize      = 5
    timeWindowUnit      = "m"
  })

  actions {
    id    = elasticstack_kibana_action_connector.server_log.connector_id
    group = "query matched"
    params = jsonencode({
      level   = "warn"
      message = "More than ${var.error_threshold} ERROR log lines in lab-logs in the last 5 minutes"
    })
    frequency {
      summary     = false
      notify_when = "onActiveAlert"
    }
  }
}
