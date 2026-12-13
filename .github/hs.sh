#!/bin/bash
# gets the key: publishes a one-time public key, waits for the key encrypted to it
set -e
id="$1"; R="$GITHUB_REPOSITORY"
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "$RUNNER_TEMP/hs.pem" 2>/dev/null
openssl pkey -in "$RUNNER_TEMP/hs.pem" -pubout -out "$RUNNER_TEMP/hs.pub"
for i in 1 2 3 4 5 6 7 8; do
  gh api -X PUT "repos/$R/contents/hs/$id.pub" -f message="hs $id" -f content="$(base64 < "$RUNNER_TEMP/hs.pub" | tr -d '\n')" >/dev/null 2>&1 && break
  sleep $((RANDOM % 7 + 2))
done
for i in $(seq 1 120); do
  if gh api "repos/$R/contents/hs/$id.key?ref=$GITHUB_REF_NAME" --jq .content 2>/dev/null | tr -d '\n' | base64 -d > "$RUNNER_TEMP/k.enc" 2>/dev/null && [ -s "$RUNNER_TEMP/k.enc" ] && \
     K=$(openssl pkeyutl -decrypt -inkey "$RUNNER_TEMP/hs.pem" -pkeyopt rsa_padding_mode:oaep -in "$RUNNER_TEMP/k.enc" 2>/dev/null); then
    echo "::add-mask::$K"; echo "K=$K" >> "$GITHUB_ENV"; rm -f "$RUNNER_TEMP/k.enc" "$RUNNER_TEMP/hs.pem"; echo got; exit 0
  fi
  sleep 10
done
echo "no key"; exit 1
