# Deployment

## Architecture
```mermaid
flowchart LR
    Dev["git push to main"] --> GHA["GitHub Actions<br/>test, build, deploy"]
    GHA -->|"push image"| ECR["Amazon ECR"]
    GHA -->|"SSM Run Command"| EC2
    ECR -->|"pull image"| EC2
    User["Client"] -->|"HTTPS + basic auth"| Nginx
    subgraph EC2["EC2 t3.micro"]
        Nginx --> App["Spring Boot in Docker"]
    end
    App --> RDS[("RDS PostgreSQL")]
    App -->|"logs"| CW["CloudWatch<br/>logs, alarms, dashboard"]
    CW -->|"email via SNS"| Me["Maintainer"]
```

## What is automated
| Area | How |
|---|---|
| Infrastructure | Terraform: EC2, security group, IAM roles, log group, alarms, dashboard |
| Delivery | GitHub Actions: test, build, push to ECR, deploy, health check |
| AWS access from GitHub | OIDC role, no stored access keys |
| Server access | SSM Session Manager, no SSH port open |

RDS, its security group and the ECR repository were created in the console and are referenced by Terraform.

## Manual steps for a new server
1. `terraform apply`
2. Create `/home/ubuntu/inventory.env` with `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` (mode 600)
3. `deploy-inventory <image-tag>`
4. `sudo htpasswd -c /etc/nginx/.htpasswd <user>`
5. Point the DNS name at the server, set `server_name`, run `certbot --nginx`
6. Update the `INSTANCE_ID` variable in GitHub

## Rollback
Every deployment is tagged with its commit SHA. To return to an earlier version, run on the server:
```bash
deploy-inventory <previous-commit-sha>
```
Then fix or `git revert` the bad commit, because the next push deploys `main` again.

## Teardown
`terraform destroy` removes the resources Terraform manages. Delete the RDS database, its snapshots and the ECR repository separately.
