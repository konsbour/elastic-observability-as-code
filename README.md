# elastic-observability-as-code

[![ci](https://github.com/konsbour/elastic-observability-as-code/actions/workflows/ci.yml/badge.svg)](https://github.com/konsbour/elastic-observability-as-code/actions/workflows/ci.yml)

Elasticsearch and Kibana configuration managed with **Terraform**, using the official [`elastic/elasticstack`](https://registry.terraform.io/providers/elastic/elasticstack/latest) provider. Instead of clicking through Kibana or running `curl` commands by hand, every log-pipeline and alerting object is declared in code, reviewed in a pull request and applied the same way in every environment.

## What Terraform creates

```mermaid
flowchart LR
    subgraph Elasticsearch
      ILM[ILM policy<br/>lab-logs<br/>rollover 1d / 1gb, delete after N days]
      CT1[component template<br/>lab-logs-mappings]
      CT2[component template<br/>lab-logs-settings]
      IT[index template lab-logs<br/>lab-logs-* = data streams]
      P[ingest pipeline<br/>lab-logs-parse]
      CT1 --> IT
      CT2 --> IT
      CT2 -. uses .-> ILM
      CT2 -. default pipeline .-> P
    end
    subgraph Kibana
      S[space: observability-lab]
      DV1[data view: Lab logs]
      DV2[data view: APM traces]
      C[connector: server log]
      R[rule: Error spike<br/>ERROR lines > threshold in 5m]
      S --> DV1
      S --> DV2
      S --> R
      R --> C
    end
```

| File | Objects |
|---|---|
| [`ilm.tf`](terraform/ilm.tf) | Index lifecycle policy: hot phase with rollover, delete after `log_retention_days` |
| [`templates.tf`](terraform/templates.tf) | Component templates for mappings and settings, index template that makes `lab-logs-*` data streams |
| [`pipeline.tf`](terraform/pipeline.tf) | Ingest pipeline that parses `ERROR checkout-service: payment timeout` into `log.level`, `service.name` and `message` (grok), keeps the raw line in `event.original` |
| [`kibana.tf`](terraform/kibana.tf) | Kibana space and two data views (lab logs, APM traces) |
| [`alerting.tf`](terraform/alerting.tf) | Server-log connector and an Elasticsearch query rule that fires on more than `error_threshold` ERROR lines in 5 minutes |

## Run it

Requirements: Docker with Compose, Terraform 1.7+. No Docker locally? Use **GitHub Codespaces** (Code → Codespaces → Create codespace); Terraform can be added with `sudo apt-get install terraform` after adding the HashiCorp apt repository.

```bash
docker compose up -d                 # Elasticsearch + Kibana with security on, wait until Kibana is "available"

# Credentials for Terraform come from the environment, never from the code
export ELASTICSEARCH_USERNAME=elastic ELASTICSEARCH_PASSWORD=lab-elastic-pw
export KIBANA_USERNAME=elastic        KIBANA_PASSWORD=lab-elastic-pw

cd terraform
terraform init                       # downloads the elastic/elasticstack provider
terraform plan                       # shows what will be created
terraform apply                      # creates it
cd .. && bash scripts/verify.sh      # end-to-end checks (KEEP_TEST_DATA=1 keeps the sample logs for Kibana)
```

```
Pipeline parses a log line
  [OK]   log.level = ERROR (uppercased)
  [OK]   service.name = checkout-service
  ...
Data stream with ILM
  [OK]   data stream uses the lab-logs policy
  [OK]   5 ERROR documents searchable by log.level
```

Change something (for example `-var log_retention_days=30`) and run `terraform plan` again: Terraform shows only the ILM delete phase changing. `terraform destroy` removes everything it created.

## Variables

| Variable | Default | Meaning |
|---|---|---|
| `elasticsearch_url` / `kibana_url` | `http://localhost:9200` / `:5601` | Endpoints |
| `log_retention_days` | `7` | Days before ILM deletes old indices (validated: 1–365) |
| `rollover_max_size` | `1gb` | Primary shard size that triggers a rollover (validated: `500mb`, `1gb`, ...) |
| `error_threshold` | `20` | ERROR lines in 5 minutes that trigger the alert |
| `space_id` | `observability-lab` | Kibana space for the data views, connector and rule |

## Tests and CI

| Stage | What it proves |
|---|---|
| `terraform fmt`, `validate`, `tflint` | Formatting, syntax and lint rules |
| `terraform test` ([`tests/plan.tftest.hcl`](terraform/tests/plan.tftest.hcl)) | Unit tests with a **mocked provider**: defaults, variable wiring into ILM and settings, and that invalid inputs are rejected by validation |
| `apply` job | Real `terraform apply` against Elasticsearch and Kibana in Docker, then [`verify.sh`](scripts/verify.sh) |
| `plan -detailed-exitcode` after apply | **No drift**: a second plan must find nothing to change |
| `destroy` | Everything Terraform created can be removed again |

## Notes

- **State**: the lab keeps Terraform state locally (`terraform.tfstate`). A team would use a remote backend with locking (S3 + DynamoDB, Terraform Cloud, ...) so two people cannot apply at the same time.
- **Security**: Elasticsearch runs with security on. A one-shot `setup` container sets the password of the built-in `kibana_system` user, and Kibana uses fixed encryption keys so alerting rules and connectors survive restarts. Terraform reads `ELASTICSEARCH_USERNAME` / `ELASTICSEARCH_PASSWORD` and `KIBANA_USERNAME` / `KIBANA_PASSWORD` from the environment. The passwords in `docker-compose.yml` are lab defaults; HTTP is not encrypted, so a real deployment adds TLS and a dedicated, least-privilege user or an API key for Terraform.
- Pairs with [elastic-apm-lab](https://github.com/konsbour/elastic-apm-lab): point `elasticsearch_url` and `kibana_url` at that stack and the `APM traces` data view shows its traces.

## Next steps

- APM latency threshold rule and SLOs for the services in elastic-apm-lab
- Kibana dashboards as code
- Separate dev / prod variable files and a remote backend
