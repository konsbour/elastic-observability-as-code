variable "elasticsearch_url" {
  description = "Elasticsearch HTTP endpoint"
  type        = string
  default     = "http://localhost:9200"
}

variable "kibana_url" {
  description = "Kibana HTTP endpoint"
  type        = string
  default     = "http://localhost:5601"
}

variable "log_retention_days" {
  description = "How many days application logs are kept before ILM deletes them"
  type        = number
  default     = 7

  validation {
    condition     = var.log_retention_days >= 1 && var.log_retention_days <= 365
    error_message = "log_retention_days must be between 1 and 365."
  }
}

variable "rollover_max_size" {
  description = "Roll over to a new backing index when a primary shard reaches this size"
  type        = string
  default     = "1gb"

  validation {
    condition     = can(regex("^[0-9]+(mb|gb)$", var.rollover_max_size))
    error_message = "rollover_max_size must look like 500mb or 1gb."
  }
}

variable "error_threshold" {
  description = "Alert when more than this many ERROR log lines arrive within 5 minutes"
  type        = number
  default     = 20

  validation {
    condition     = var.error_threshold > 0
    error_message = "error_threshold must be greater than 0."
  }
}

variable "space_id" {
  description = "Kibana space that holds the data views, connector and rule"
  type        = string
  default     = "observability-lab"

  validation {
    condition     = can(regex("^[a-z0-9_-]+$", var.space_id))
    error_message = "space_id may contain only lowercase letters, digits, '_' and '-'."
  }
}
