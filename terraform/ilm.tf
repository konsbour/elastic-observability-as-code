# Index lifecycle: write to a "hot" index, roll over daily or by size, delete after the retention period.
resource "elasticstack_elasticsearch_index_lifecycle" "logs" {
  name = "lab-logs"

  hot {
    min_age = "0ms"
    rollover {
      max_age                = "1d"
      max_primary_shard_size = var.rollover_max_size
    }
  }

  delete {
    min_age = "${var.log_retention_days}d"
    delete {}
  }
}
