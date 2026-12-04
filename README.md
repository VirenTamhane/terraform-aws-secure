# Secure AWS Foundation with Terraform

A production-minded, security-first AWS baseline provisioned entirely as code with Terraform. This project demonstrates infrastructure-as-code, least-privilege IAM, encryption, audit logging, and automated security scanning in CI.

## What this builds

- **Encrypted S3 bucket** with versioning enabled and all public access blocked (server-side encryption, AES-256).
- **Least-privilege IAM role** scoped to a single bucket, granting only read/write/list — no wildcard permissions.
- **Multi-region CloudTrail** that records all account activity to a dedicated, locked-down log bucket for audit and investigation.
- **Automated security scanning in CI** (GitHub Actions) using tfsec and Checkov, which fail the build on insecure configurations such as public buckets or over-permissioned policies.

## Architecture

```
Terraform (local)  ->  AWS
  provider.tf        (AWS provider, us-east-2)
  main.tf            S3 bucket  -> encryption, versioning, public-access block
                     IAM role   -> least-privilege policy (one bucket only)
                     CloudTrail -> multi-region trail -> dedicated log bucket

GitHub Actions (on push)
  tfsec + Checkov    -> scan Terraform -> fail build on insecure config
```

## Security decisions

- **Public access blocked** on every bucket (all four block settings) to prevent the most common cause of S3 data exposure.
- **Encryption at rest** enabled by default on stored objects.
- **Least privilege**: the IAM role grants only the specific S3 actions needed, scoped to one bucket, with a trust policy limited to EC2.
- **Auditability**: CloudTrail captures all API activity across regions for forensic and compliance visibility.
- **Shift-left security**: misconfigurations are caught automatically in CI before they reach production.

## How to run

Prerequisites: Terraform, AWS CLI configured with credentials.

```
terraform init      # download the AWS provider
terraform plan      # preview what will be created
terraform apply     # build the resources
terraform destroy   # tear everything down
```

## What I'd do differently / next steps

- Use a dedicated least-privilege IAM policy for the deploy user instead of broad admin.
- Add KMS customer-managed keys for encryption instead of AES-256 default.
- Store Terraform state remotely (S3 backend + DynamoDB lock) instead of local state.
- Add an OPA/Conftest policy to enforce custom org rules in CI.

## Development approach

Built with Terraform and the AWS provider. I used AI coding assistants (GitHub Copilot, Claude) to accelerate development and explore design options, reviewing and understanding every line so I can defend the architecture and security trade-offs. This reflects how I work day to day: pairing modern tooling with careful review to ship faster without sacrificing understanding.
