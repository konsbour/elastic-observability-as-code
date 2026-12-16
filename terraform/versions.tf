terraform {
  required_version = ">= 1.7.0"

  required_providers {
    elasticstack = {
      source  = "elastic/elasticstack"
      version = ">= 0.16.0, < 1.0.0"
    }
  }
}
