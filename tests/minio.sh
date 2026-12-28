#!/bin/bash
# Runs the live test against a MinIO server started for it on 127.0.0.1, with keys made up for this run.
# Needs minio, mc and blood on the PATH.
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
mc --config-dir "$T/mc" --quiet alias set test "http://127.0.0.1:$PORT" "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD" >logs/mc.log 2>&1 || { cat logs/mc.log; exit 1; }
mc --config-dir "$T/mc" --quiet mb test/blood-s3-test >>logs/mc.log 2>&1 || { cat logs/mc.log; exit 1; }
S3_TEST_ENDPOINT="http://127.0.0.1:$PORT" S3_TEST_BUCKET=blood-s3-test S3_TEST_KEY=$MINIO_ROOT_USER S3_TEST_SECRET=$MINIO_ROOT_PASSWORD \
    blood test -k "a real service" --show-output
