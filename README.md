# Démo Cluster Haute Disponibilité — keepalived + VRRP

Basculement automatique d'une adresse IP virtuelle (VIP) entre deux nœuds
nginx en cas de panne du maître, puis reprise à chaud.

## Topologie

- Réseau Docker `ha-net` : 172.30.50.0/24
- VIP : `172.30.50.100`
- Nœuds : `ha-master` (priorité 150), `ha-backup` (priorité 100)
- Protocole : VRRP unicast (keepalived)

## Lancer la démo

```bash
./demo.sh
```

Le script crée le réseau, démarre les deux conteneurs, vérifie la VIP
active puis simule une panne du maître et observe le basculement.

## Contenu

- `demo.sh` — script complet de la démonstration (création, test, failover, reprise)
