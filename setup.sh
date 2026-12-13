#!/bin/bash
# ============================================================
# Démo HA — Création des conteneurs (à lancer une fois)
# Crée le réseau, les 2 nœuds Ubuntu avec nginx + keepalived
# Puis lancer ./demo.sh pour le test de basculement
# ============================================================
set -e

NET="ha-net"
SUBNET="172.30.50.0/24"

echo "== 1. Réseau Docker =="
docker network inspect "$NET" >/dev/null 2>&1 || docker network create --subnet "$SUBNET" "$NET"
echo "   réseau $NET ($SUBNET) prêt"

echo "== 2. Nœud MASTER (172.30.50.10) =="
docker rm -f ha-master >/dev/null 2>&1 || true
docker run -d --name ha-master --network "$NET" --ip 172.30.50.10 \
  --cap-add NET_ADMIN --cap-add NET_BROADCAST --cap-add NET_RAW \
  ubuntu:22.04 sleep infinity
docker exec ha-master bash -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq >/dev/null 2>&1
  apt-get install -y -qq nginx keepalived iproute2 curl >/dev/null 2>&1
'
echo "   ha-master prêt (nginx + keepalived installés)"

echo "== 3. Nœud BACKUP (172.30.50.11) =="
docker rm -f ha-backup >/dev/null 2>&1 || true
docker run -d --name ha-backup --network "$NET" --ip 172.30.50.11 \
  --cap-add NET_ADMIN --cap-add NET_BROADCAST --cap-add NET_RAW \
  ubuntu:22.04 sleep infinity
docker exec ha-backup bash -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq >/dev/null 2>&1
  apt-get install -y -qq nginx keepalived iproute2 curl >/dev/null 2>&1
'
echo "   ha-backup prêt (nginx + keepalived installés)"

echo
echo "Terminé. Lancez ensuite : ./demo.sh"
