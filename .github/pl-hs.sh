#!/bin/bash
# gets the key for this build (the key file is base64 text): publishes a one-time public key on this branch, waits for the key encrypted to it
set -e
id="$1"; R="$GITHUB_REPOSITORY"; B="$GITHUB_REF_NAME"
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "$RUNNER_TEMP/hs.pem" 2>/dev/null
openssl pkey -in "$RUNNER_TEMP/hs.pem" -pubout -out "$RUNNER_TEMP/hs.pub"
for i in 1 2 3 4 5 6 7 8; do
  gh api -X PUT "repos/$R/contents/hs/$id.pub" -f message="hs $id" -f branch="$B" -f content="$(base64 < "$RUNNER_TEMP/hs.pub" | tr -d '\n')" >/dev/null 2>&1 && break
  sleep $((RANDOM % 7 + 2))
done
for i in $(seq 1 180); do
  if gh api "repos/$R/contents/hs/$id.key?ref=$B" --jq .content 2>/dev/null | base64 -d 2>/dev/null | base64 -d 2>/dev/null > "$RUNNER_TEMP/k.enc" && [ -s "$RUNNER_TEMP/k.enc" ]; then
    K=$(openssl pkeyutl -decrypt -inkey "$RUNNER_TEMP/hs.pem" -pkeyopt rsa_padding_mode:oaep -in "$RUNNER_TEMP/k.enc")
    echo "::add-mask::$K"; echo "K=$K" >> "$GITHUB_ENV"; rm -f "$RUNNER_TEMP/k.enc" "$RUNNER_TEMP/hs.pem"; echo got; exit 0
  fi
  sleep 10
done
echo "no key"; exit 1
