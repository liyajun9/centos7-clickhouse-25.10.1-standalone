#!/bin/bash
# start.sh

DATA_DIR="/data/clickhouse"
LOG_DIR="$DATA_DIR/log"
RUN_DIR="$DATA_DIR/run/clickhouse-server"

mkdir -p "$LOG_DIR" "$RUN_DIR"
chown -R clickhouse:clickhouse "$DATA_DIR"
chmod -R 755 "$DATA_DIR"

echo "Starting ClickHouse server..."
exec runuser -u clickhouse -- \
    /usr/bin/clickhouse server \
    --config-file=/etc/clickhouse-server/config.xml \
    --pid-file=/data/clickhouse/run/clickhouse-server/clickhouse-server.pid
