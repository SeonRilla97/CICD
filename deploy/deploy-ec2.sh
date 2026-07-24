#!/usr/bin/env sh

set -eu

if [ "$#" -ne 3 ]; then
  echo "Usage: $0 <host> <user> <jar-file>" >&2
  exit 1
fi

EC2_HOST="$1"
EC2_USER="$2"
JAR_FILE="$3"
SSH_OPTIONS="-o BatchMode=yes -o StrictHostKeyChecking=accept-new"

scp ${SSH_OPTIONS} "${JAR_FILE}" "${EC2_USER}@${EC2_HOST}:/tmp/commerce-api.jar"
scp ${SSH_OPTIONS} deploy/commerce-api.service \
  "${EC2_USER}@${EC2_HOST}:/tmp/commerce-api.service"

ssh ${SSH_OPTIONS} "${EC2_USER}@${EC2_HOST}" '
  set -eu
  sudo install -d -o commerce-api -g commerce-api /opt/commerce-api
  sudo install -o commerce-api -g commerce-api -m 0644 \
    /tmp/commerce-api.jar /opt/commerce-api/commerce-api.jar
  sudo install -o root -g root -m 0644 \
    /tmp/commerce-api.service /etc/systemd/system/commerce-api.service
  sudo systemctl daemon-reload
  sudo systemctl enable commerce-api
  sudo systemctl restart commerce-api
  sudo systemctl --no-pager --full status commerce-api
  rm -f /tmp/commerce-api.jar /tmp/commerce-api.service
'
