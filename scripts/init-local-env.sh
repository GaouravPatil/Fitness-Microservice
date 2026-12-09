#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -e .env ]]; then
  echo "Using existing .env"
  exit 0
fi

umask 077
work=$(mktemp -d .fitness-init.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "$work/private.pem"
private=$(openssl pkcs8 -topk8 -nocrypt -in "$work/private.pem" -outform DER | openssl base64 -A)
public=$(openssl pkey -in "$work/private.pem" -pubout -outform DER | openssl base64 -A)
internal=$(openssl rand -hex 32)
kafka=$(openssl rand -hex 32)
eureka=$(openssl rand -hex 32)

while IFS= read -r line || [[ -n $line ]]; do
  case "$line" in
    JWT_PRIVATE_KEY=*) line="JWT_PRIVATE_KEY=$private" ;;
    JWT_PUBLIC_KEY=*) line="JWT_PUBLIC_KEY=$public" ;;
    INTERNAL_API_KEY=*|INTERNAL_API_KEYS=*) line="${line%%=*}=$internal" ;;
    EUREKA_PASSWORD=*) line="EUREKA_PASSWORD=$eureka" ;;
    KAFKA_SASL_PASSWORD=*|KAFKA_SASL_JAAS_CONFIG=*)
      line=${line//replace-with-a-long-random-password/$kafka} ;;
  esac
  printf '%s\n' "$line"
done < .env.example > "$work/env"
ln "$work/env" .env
echo "Created .env with local credentials"
