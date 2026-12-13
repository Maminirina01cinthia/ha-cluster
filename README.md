# Démo Cluster Haute Disponibilité — keepalived + VRRP

Basculement automatique d'une **adresse IP virtuelle (VIP)** entre deux
nœuds nginx en cas de panne du maître, puis reprise à chaud — le service
reste disponible sans interruption côté client.

## Prérequis

- Docker 20.10+
- ~500 Mo de RAM libres
- Le conteneur doit avoir les capabilities `NET_ADMIN` (fourni par `setup.sh`)

## Démarrage rapide

```bash
git clone https://github.com/Maminirina01cinthia/ha-cluster.git
cd ha-cluster

# 1. Créer les conteneurs (une seule fois — ~1 min : apt install)
chmod +x setup.sh demo.sh
./setup.sh

# 2. Lancer la démonstration de basculement
./demo.sh
```

## Ce que fait `demo.sh`

1. **État initial** — la VIP `172.30.50.100` est sur le **master**
   `curl http://172.30.50.100/` → « SITE PRINCIPAL - MASTER »
2. **Panne du master** — `docker stop ha-master`
   → le **backup** prend la VIP en ~5 s
   `curl http://172.30.50.100/` → « SITE DE SECOURS - BACKUP »
3. **Reprise** — `docker start ha-master`
   → le master reprend la VIP (reprise à chaud)

## Topologie

```
Réseau Docker ha-net : 172.30.50.0/24
VIP                : 172.30.50.100  (flottante)
ha-master (MASTER) : 172.30.50.10   priorité 150
ha-backup (BACKUP) : 172.30.50.11   priorité 100
Protocole          : VRRP unicast (keepalived)
```

## Contenu du dépôt

| Fichier | Rôle |
|---|---|
| `setup.sh` | Crée le réseau + les 2 conteneurs (nginx + keepalived) |
| `demo.sh` | Configure VRRP et déroule le test de failover complet |

## Commandes manuelles utiles

```bash
# Qui détient la VIP ?
docker exec ha-master  ip -4 addr show eth0 | grep 172.30.50.100
docker exec ha-backup  ip -4 addr show eth0 | grep 172.30.50.100

# Test rapide
curl -s http://172.30.50.100/

# Logs keepalived
docker exec ha-master keepalived -f /etc/keepalived/keepalived.conf -l --log-console &
```

## Nettoyage

```bash
docker rm -f ha-master ha-backup
docker network rm ha-net
```

## Dépannage

| Problème | Solution |
|---|---|
| `demo.sh` : « No such container » | Lancer d'abord `./setup.sh` |
| VIP ne bascule pas | Vérifier les capabilities : `docker inspect ha-master \| grep CapAdd` |
| `curl` timeout sur la VIP | Attendre 6 s après le stop (timer VRRP), retester |
| apt échoue dans setup.sh | Redriver : `docker exec ha-master apt-get update` puis relancer |
| Port déjà pris | Les conteneurs n'exposent pas de port hôte — communication via réseau Docker |
