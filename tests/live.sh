#!/bin/bash
# Runs the live tests; tests/minio.sh and tests/aws.sh call it with the S3_TEST_ variables set.
# Every object goes under one new prefix. At the end, whatever is left under that prefix is removed.
# Needs aws and blood on the PATH.
cd "$(dirname "$0")/.." || exit 1
: "${S3_TEST_ENDPOINT:?}" "${S3_TEST_BUCKET:?}" "${S3_TEST_REGION:?}" "${S3_TEST_KEY:?}" "${S3_TEST_SECRET:?}"
mkdir -p logs
T=$(mktemp -d) || exit 1
export S3_TEST_PREFIX="blood-s3-test/$(date +%Y%m%d%H%M%S)-$RANDOM$RANDOM/"
export AWS_ACCESS_KEY_ID=$S3_TEST_KEY AWS_SECRET_ACCESS_KEY=$S3_TEST_SECRET AWS_DEFAULT_REGION=$S3_TEST_REGION
export AWS_ENDPOINT_URL=$S3_TEST_ENDPOINT AWS_MAX_ATTEMPTS=3 AWS_PAGER=""
unset AWS_PROFILE AWS_REGION AWS_SESSION_TOKEN
[ -n "$S3_TEST_TOKEN" ] && export AWS_SESSION_TOKEN=$S3_TEST_TOKEN
LIMITS="--cli-connect-timeout 5 --cli-read-timeout 30"

clean() {
    echo "$(date +%T) removing s3://$S3_TEST_BUCKET/$S3_TEST_PREFIX"
    aws s3 rm $LIMITS --recursive --only-show-errors "s3://$S3_TEST_BUCKET/$S3_TEST_PREFIX" || echo "objects may be left there"
    aws s3api list-multipart-uploads $LIMITS --bucket "$S3_TEST_BUCKET" --prefix "$S3_TEST_PREFIX" \
        --query 'Uploads[].[UploadId,Key]' --output text >"$T/uploads" || echo "parts of uploads may be left there"
    while IFS=$'\t' read -r id key; do
        [ -n "$key" ] && aws s3api abort-multipart-upload $LIMITS --bucket "$S3_TEST_BUCKET" --key "$key" --upload-id "$id"
    done <"$T/uploads"
    rm -r "$T"
    echo "$(date +%T) done"
}
trap clean EXIT

mkdir "$T/many"
for i in $(seq 10000 11099); do printf x >"$T/many/$i"; done
echo "$(date +%T) uploading 1100 small objects to s3://$S3_TEST_BUCKET/$S3_TEST_PREFIX"
aws s3 cp $LIMITS --recursive --only-show-errors "$T/many" "s3://$S3_TEST_BUCKET/${S3_TEST_PREFIX}many/" || exit 1

echo "$(date +%T) running the live tests; output is in $PWD/logs/live.log"
BLOOD_NO_VERDICT_CACHE=1 blood test -k "a real service" --show-output --timeout 300 >logs/live.log 2>&1
code=$?
cat logs/live.log
for name in plain signed many; do
    grep -q "live: $name passed" logs/live.log || { echo "the $name test did not finish"; code=1; }
done
echo "$(date +%T) live tests: $([ $code = 0 ] && echo passed || echo FAILED)"
exit $code
