# ask-the-docs-terraform

**Infrastructure-as-Code (AWS + Terraform) for the Ask the Docs RAG stack.** One `terraform apply` stands up a production-shaped deployment:

- **ALB** (public) → **ECS Fargate** service running **web + api** containers in one task (web reaches api on `localhost:8000`)
- **RDS PostgreSQL 16** (private, pgvector-ready) for the vector store
- **AWS Secrets Manager** for the model key (injected into the API container via `secrets`)
- **S3** bucket for docs (versioned, public access blocked)
- **CloudWatch** logs, **ECR-free** (pulls public GHCR images), **autoscaling** on CPU (2→6)
- Security groups segmented: ALB → app → DB

Images come from the [`ask-the-docs`](https://github.com/joshbarros/ask-the-docs) CI pipeline (GHCR).

## Quick start

```bash
cp terraform.tfvars.example terraform.tfvars   # fill db_password + openrouter_api_key
terraform init
terraform plan
terraform apply
```

Then open `terraform output alb_url`.

HTTPS: set `acm_certificate_arn` (an ACM cert for your domain) to enable a 443 listener.

## What gets created
| layer | resource |
|---|---|
| Edge | `aws_lb` + target group + HTTP(80)/optional HTTPS(443) |
| Compute | `aws_ecs_cluster`, `aws_ecs_task_definition` (web+api), `aws_ecs_service`, autoscaling |
| Data | `aws_db_instance` (postgres 16) + `aws_db_subnet_group` + SGs |
| Config | `aws_secretsmanager_secret` (+version), CloudWatch log group |
| Storage | `aws_s3_bucket` (versioned, private) |
| IAM | ECS execution role (logs + secret read), task role |

## Cost (approx, us-east-1)
ALB ~$16/mo + Fargate (2 tasks, 0.5 vCPU/1GB) ~$30/mo + RDS db.t4g.micro ~$13/mo + S3/logs pennies. Tear down with `terraform destroy`.

## Notes / caveats
- This module uses the **default VPC** for a fast, low-friction demo. For production, move to a dedicated VPC with **private subnets + NAT**.
- `db_password` / `openrouter_api_key` end up in **Terraform state** — use a remote backend (S3+DynamoDB) and never commit state.
- pgvector: after the DB is up, run `CREATE EXTENSION IF NOT EXISTS vector;` (RDS Postgres supports it).
- The API degrades gracefully without the key (BM25/extractive), but you want the key for grounded LLM answers.

## CI
`terraform fmt -check` → `terraform init -backend=false` → `terraform validate` on every push.
