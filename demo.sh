#!/bin/bash
set -e
VIP=172.30.50.100
docker exec -i ha-master bash -c 'cat > /etc/keepalived/keepalived.conf' <<'CONF'
vrrp_instance VI_1 {
    state MASTER
    interface eth0
    virtual_router_id 51
    priority 150
    advert_int 1
    unicast_src_ip 172.30.50.10
    unicast_peer { 172.30.50.11 }
    virtual_ipaddress { 172.30.50.100/24 }
}
CONF
docker exec -i ha-backup bash -c 'cat > /etc/keepalived/keepalived.conf' <<'CONF'
vrrp_instance VI_1 {
    state BACKUP
    interface eth0
    virtual_router_id 51
    priority 100
    advert_int 1
    unicast_src_ip 172.30.50.11
    unicast_peer { 172.30.50.10 }
    virtual_ipaddress { 172.30.50.100/24 }
}
CONF
docker exec ha-master bash -c 'echo "<h1 style=\"font-family:sans-serif\">SITE PRINCIPAL - MASTER (ha-master 172.30.50.10)</h1>" > /var/www/html/index.html'
docker exec ha-backup bash -c 'echo "<h1 style=\"font-family:sans-serif\">SITE DE SECOURS - BACKUP (ha-backup 172.30.50.11)</h1>" > /var/www/html/index.html'
docker exec -d ha-master nginx
docker exec -d ha-backup nginx
docker exec -d ha-master nginx
docker exec -d ha-master keepalived -f /etc/keepalived/keepalived.conf
docker exec -d ha-backup keepalived -f /etc/keepalived/keepalived.conf
sleep 5

echo "########## 1. ÉTAT INITIAL : le VIP est sur le MASTER ##########"
echo "\$ docker exec ha-master ip -4 addr show eth0 | grep inet"
docker exec ha-master ip -4 addr show eth0 | grep inet
echo
echo "\$ curl -s http://$VIP/"
curl -s --max-time 5 http://$VIP/ || echo "(timeout)"
echo

echo "########## 2. PANNE DU MASTER ##########"
echo "\$ docker stop ha-master"
docker stop ha-master
sleep 6
echo
echo "\$ docker exec ha-backup ip -4 addr show eth0 | grep inet"
docker exec ha-backup ip -4 addr show eth0 | grep inet
echo
echo "\$ curl -s http://$VIP/"
curl -s --max-time 5 http://$VIP/ || echo "(timeout)"
echo

echo "########## 3. RETOUR DU MASTER (reprise) ##########"
echo "\$ docker start ha-master"
docker start ha-master
docker exec -d ha-master nginx
docker exec -d ha-master keepalived -f /etc/keepalived/keepalived.conf
sleep 12
docker exec ha-master ip -4 addr show eth0 | grep inet || true
echo "\$ curl -s http://$VIP/"
curl -s --max-time 5 http://$VIP/ || echo "(timeout)"
echo
