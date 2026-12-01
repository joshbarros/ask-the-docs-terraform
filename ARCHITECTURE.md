# Architecture

```mermaid
flowchart TB
    U[Internet] -->|HTTP/HTTPS| ALB[Application Load Balancer]
    ALB -->|:3000| T

    subgraph ECS["ECS Fargate task (web + api)"]
        T[web container :3000] -->|localhost:8000| A[api container :8000]
    end

    A -->|GetSecretValue| SM[(Secrets Manager<br/>OPENROUTER_API_KEY)]
    A -->|5432| DB[(RDS Postgres 16<br/>pgvector-ready)]
    T --> LOG[(CloudWatch Logs)]
    A --> LOG
    A -. reads .-> S3[(S3 docs bucket)]
    ASG[App Auto Scaling<br/>CPU 70%] -.scales.-> ECS
```

## Resources
| concern | resource |
|---|---|
| Edge / TLS | `aws_lb`, `aws_lb_listener.http`, optional `.https` |
| Compute | `aws_ecs_cluster`, `aws_ecs_task_definition`, `aws_ecs_service` |
| Scaling | `aws_appautoscaling_target` + `aws_appautoscaling_policy` |
| Data | `aws_db_instance`, `aws_db_subnet_group` |
| Secrets | `aws_secretsmanager_secret(_version)` |
| Logs | `aws_cloudwatch_log_group` |
| Storage | `aws_s3_bucket(+versioning,+public_access_block)` |
| IAM | `aws_iam_role.exec` (+secret policy), `aws_iam_role.task` |
| Network | security groups `alb → app → db` |

## Key decisions
- **Two containers, one task** — web reaches api at `localhost:8000`; no service discovery needed, single scaling unit.
- **Secrets Manager → `secrets`** — the model key is never in env or the image.
- **Public GHCR images** — no ECR/registry to manage.
- **CPU target-tracking autoscaling** — retrieval/rerank is CPU-bound; CPU is a good first signal.
- **Segmented security groups** — DB only accepts traffic from the app SG; app only from ALB.
- **Default VPC** for low friction; documented path to private subnets + NAT for prod.
