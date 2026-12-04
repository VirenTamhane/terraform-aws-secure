# Secure AWS Foundation with Terraform

A production-minded, security-first AWS baseline provisioned entirely as code with Terraform, with automated security scanning in CI. This project demonstrates infrastructure-as-code, least-privilege IAM, KMS encryption, audit logging, and a security-scanning pipeline that passes 83 controls.

## What this builds

- **Encrypted S3 buckets** (customer-managed KMS keys, key rotation enabled) with versioning and all public access blocked.
- **Least-privilege IAM role** scoped to a single bucket, granting only read/write/list, with a trust policy limited to EC2.
- **Multi-region CloudTrail** with log file validation, writing to a dedicated, locked-down, encrypted log bucket.
- **S3 access logging** so activity on the primary bucket is recorded to a separate audit bucket.
- **Automated security scanning in CI** (GitHub Actions + Checkov) that runs on every push.

## Screenshots

**Provisioned S3 buckets (secure, CloudTrail logs, access logs):**

![S3 buckets](screenshots/1796357409286_image.png)

**Multi-region CloudTrail actively logging account activity:**

![CloudTrail logging](screenshots/1796357415334_image.png)

**KMS (SSE-KMS) encryption enabled on the secure bucket:**

![KMS encryption](screenshots/1796357422067_image.png)

## Architecture

```
Terraform (local)  ->  AWS
  provider.tf        AWS provider, us-east-2
  main.tf            KMS key        -> customer-managed, auto-rotating
                     Secure bucket  -> KMS encryption, versioning, public-access block, access logging
                     IAM role       -> least-privilege policy (one bucket only), EC2 trust
                     CloudTrail      -> multi-region, log file validation -> dedicated log bucket
                     Log buckets    -> KMS encryption, versioning, public-access block

GitHub Actions (on every push)
  Checkov            -> scan Terraform -> report findings
```

## Security journey: build, scan, harden

This project was built iteratively using a scan-and-remediate workflow, mirroring how security issues are found and fixed in practice:

1. **Initial build** — provisioned an S3 bucket, IAM role, and CloudTrail with secure defaults (public access blocked, versioning, AES-256 encryption).
2. **Automated scan** — a Checkov pipeline flagged hardening gaps: AES-256 instead of customer-managed KMS, missing access logging, no CloudTrail log file validation, and unencrypted log buckets.
3. **Remediation** — I reviewed each finding and fixed the meaningful ones in code: switched to customer-managed **KMS keys with rotation**, enabled **S3 access logging**, added **CloudTrail log file validation**, and applied **KMS encryption and versioning to the log buckets**.
4. **Result** — the pipeline now passes **83 security controls**, with remaining lower-priority findings consciously scoped out and documented below.

## Security controls passing (selected)

- Least privilege: no wildcard actions, no privilege escalation, no data exfiltration, no credential exposure.
- KMS encryption at rest with customer-managed keys and automatic key rotation.
- Versioning enabled on all buckets, all public access blocked.
- CloudTrail enabled across all regions with log file validation.
- No hard-coded credentials in the provider.

## Known findings / next steps (deliberately scoped out)

These were reported by the scanner and intentionally deferred as production-scale hardening:

- CloudTrail KMS encryption and a dedicated KMS key policy (needs a key policy granting CloudTrail usage).
- CloudTrail to CloudWatch Logs integration and an SNS topic for real-time alerting.
- S3 cross-region replication, lifecycle policies, and event notifications.

## How to run

Prerequisites: Terraform, AWS CLI configured with credentials.

```
terraform init      # download the AWS provider
terraform plan      # preview changes
terraform apply     # build the resources
terraform destroy   # tear everything down
```

## Development approach

Built with Terraform and the AWS provider. I used AI coding assistants (GitHub Copilot, Claude) to accelerate development and explore design options, reviewing and understanding every line so I can defend the architecture and security trade-offs. This reflects how I work day to day: pairing modern tooling with careful review to ship faster without sacrificing understanding.
