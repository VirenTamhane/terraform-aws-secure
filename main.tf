resource "aws_s3_bucket" "secure_bucket" {
  bucket = "viren-secure-bucket-2026-personal-project"
}

resource "aws_s3_bucket_versioning" "secure_bucket_versioning" {
  bucket = aws_s3_bucket.secure_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

#Customer managed KMS key for encryptionbuckets and logs
resource "aws_kms_key" "main" {
  description = "KMS key for S3 and CloudTrail encryption"
  deletion_window_in_days = 7
  enable_key_rotation = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "secure_bucket_encryption" {
  bucket = aws_s3_bucket.secure_bucket.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
      kms_master_key_id = aws_kms_key.main.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "secure_bucket_block" {
    bucket = aws_s3_bucket.secure_bucket.id
    block_public_acls = true
    block_public_policy = true
    ignore_public_acls = true
    restrict_public_buckets = true
}

#The policy document: what this role is allowed to do
data "aws_iam_policy_document" "bucket_access" {
  statement {
    sid = "AllowObjectReadWrite"
    effect = "Allow"
    actions = [
        "s3:GetObject",
        "s3:PutObject",
        "s3:ListBucket",
    ]
    resources = [
        aws_s3_bucket.secure_bucket.arn,
        "${aws_s3_bucket.secure_bucket.arn}/*"
    ]
  }
}

#Who is allowed to assume this role (here:EC2 Instance)
data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type = "Service"
      identifiers = [ "ec2.amazonaws.com" ]
    }
  }
}

#The role itself
resource "aws_iam_role" "bucket_access_role" {
  name = "viren-bucket-access-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role_policy" "bucket_access_policy" {
  name = "viren-bucket-access-policy"
  role = aws_iam_role.bucket_access_role.id
  policy = data.aws_iam_policy_document.bucket_access.json
}

#Setting up new bucket to store cloud trail logs
resource "aws_s3_bucket" "trail_bucket" {
  bucket = "viren-cloudtrail-logs-2026-personal-project"
  force_destroy = true
}

#Block all public access
resource "aws_s3_bucket_public_access_block" "trail_bucket_block" {
  bucket = aws_s3_bucket.trail_bucket.id
  block_public_acls = true
  block_public_policy = true
  ignore_public_acls = true
  restrict_public_buckets = true
}

#Lookup current account info(needed for policy)
data "aws_caller_identity" "current" { }

#Policy letting the Cloudtrail service write logs into bucket
data "aws_iam_policy_document" "trail_policy" {
  statement {
    sid = "AWSCloudTrailAclCheck"
    effect = "Allow"
    principals {
      type = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions = ["s3:GetBucketAcl"]
    resources = [ aws_s3_bucket.trail_bucket.arn ]
  }

  statement {
    sid = "AWSCloudTrailWrite"
    effect = "Allow"
    principals {
      type = "Service"
      identifiers = [ "cloudtrail.amazonaws.com" ]
    }
    actions = [ "s3:PutObject" ]
    resources = [ "${aws_s3_bucket.trail_bucket.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*" ]
    condition {
      test = "StringEquals"
      variable = "s3:x-amz-acl"
      values = [ "bucket-owner-full-control" ]
    }
  }
}

#Attach that policy to log bucket
resource "aws_s3_bucket_policy" "trail_bucket_policy" {
  bucket = aws_s3_bucket.trail_bucket.id
  policy = data.aws_iam_policy_document.trail_policy.json
}

# CloudTrail will record all account activity
resource "aws_cloudtrail" "main" {
  name = "viren-account-trail"
  s3_bucket_name = aws_s3_bucket.trail_bucket.id
  include_global_service_events = true
  is_multi_region_trail = true
  enable_logging = true
  enable_log_file_validation = true

  depends_on = [ aws_s3_bucket_policy.trail_bucket_policy ]
}

#Bucket to hold S3 access logs
resource "aws_s3_bucket" "log_bucket" {
  bucket = "viren-s3-access-logs-2026-personal-project"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "log_bucket_block" {
  bucket = aws_s3_bucket.log_bucket.id
  block_public_acls = true
  block_public_policy = true
  ignore_public_acls = true
  restrict_public_buckets = true
}

#Turn on access logging for secure bucket -> writes to log bucket
resource "aws_s3_bucket_logging" "secure_bucket_logging" {
  bucket = aws_s3_bucket.secure_bucket.id
  target_bucket = aws_s3_bucket.log_bucket.id
  target_prefix = "access-logs/"
}

# Encrypt + version the S3 access-logs bucket
resource "aws_s3_bucket_server_side_encryption_configuration" "log_bucket_encryption" {
  bucket = aws_s3_bucket.log_bucket.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.main.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_versioning" "log_bucket_versioning" {
  bucket = aws_s3_bucket.log_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt + version the CloudTrail logs bucket
resource "aws_s3_bucket_server_side_encryption_configuration" "trail_bucket_encryption" {
  bucket = aws_s3_bucket.trail_bucket.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.main.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_versioning" "trail_bucket_versioning" {
  bucket = aws_s3_bucket.trail_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}
