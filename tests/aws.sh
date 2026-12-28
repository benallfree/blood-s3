#!/bin/bash
# Runs the live tests against an AWS bucket over HTTPS:
#   AWS_PROFILE=<profile> tests/aws.sh <bucket> <region>
# It makes about 2300 requests and moves about 45 MB each way.
# The keys need s3:ListBucket and s3:ListBucketMultipartUploads on the bucket, and s3:GetObject, s3:PutObject,
# s3:DeleteObject and s3:AbortMultipartUpload on blood-s3-test/* in it.
[ $# = 2 ] || { sed -n '2,6p' "$0"; exit 2; }
[ -n "$AWS_PROFILE" ] || { echo "set AWS_PROFILE to the profile to use"; exit 2; }
keys=$(aws configure export-credentials --profile "$AWS_PROFILE" --format env-no-export) || exit 1
value() { sed -n "s/^$1=//p" <<<"$keys"; }
export S3_TEST_KEY="$(value AWS_ACCESS_KEY_ID)" S3_TEST_SECRET="$(value AWS_SECRET_ACCESS_KEY)" S3_TEST_TOKEN="$(value AWS_SESSION_TOKEN)"
export S3_TEST_BUCKET=$1 S3_TEST_REGION=$2 S3_TEST_ENDPOINT="https://s3.$2.amazonaws.com" S3_TEST_PATH_STYLE=0
exec "$(dirname "$0")/live.sh"
