#!/bin/bash
# Runs the live tests against a MinIO server started for them on 127.0.0.1, with keys made up for this run.
# Needs minio, aws and blood on the PATH.
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); mkdir -p logs
export MINIO_ROOT_USER=test-$RANDOM$RANDOM MINIO_ROOT_PASSWORD=secret/+$RANDOM$RANDOM$RANDOM MINIO_BROWSER=off MINIO_UPDATE=off
PORT=${PORT:-19531}
minio server "$T/data" --address "127.0.0.1:$PORT" </dev/null >logs/minio.log 2>&1 &
SERVER=$!
trap 'kill $SERVER' EXIT
ready=no
for i in $(seq 1 40); do
    curl -s -m 2 -o "$T/health" -f "http://127.0.0.1:$PORT/minio/health/ready" && ready=yes && break
    sleep 0.25
done
echo "minio ready: $ready"; [ $ready = yes ] || { cat logs/minio.log; exit 1; }
export S3_TEST_ENDPOINT="http://127.0.0.1:$PORT" S3_TEST_BUCKET=blood-s3-test S3_TEST_REGION=us-east-1 S3_TEST_PATH_STYLE=1
export S3_TEST_KEY=$MINIO_ROOT_USER S3_TEST_SECRET=$MINIO_ROOT_PASSWORD S3_TEST_TOKEN=
AWS_ACCESS_KEY_ID=$S3_TEST_KEY AWS_SECRET_ACCESS_KEY=$S3_TEST_SECRET AWS_DEFAULT_REGION=us-east-1 \
    aws --endpoint-url "$S3_TEST_ENDPOINT" s3 mb "s3://$S3_TEST_BUCKET" || exit 1
tests/live.sh
