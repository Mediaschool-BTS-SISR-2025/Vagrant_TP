#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

# Update & outils de base
apt-get update -y
apt-get install -y wget tar gnupg2 apt-transport-https lsb-release ca-certificates curl mailutils

# Création dossiers
mkdir -p /etc/prometheus /var/lib/prometheus /usr/local/alertmanager /usr/local/bin /var/lib/alertmanager

# --------------------
# Node Exporter
# --------------------
NODE_VER="1.9.1"
cd /tmp
wget -q "https://github.com/prometheus/node_exporter/releases/download/v${NODE_VER}/node_exporter-${NODE_VER}.linux-amd64.tar.gz"
tar xzf node_exporter-${NODE_VER}.linux-amd64.tar.gz
install -m 0755 node_exporter-${NODE_VER}.linux-amd64/node_exporter /usr/local/bin/node_exporter

cat >/etc/systemd/system/node_exporter.service <<'EOF'
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=root
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now node_exporter

# --------------------
# Prometheus
# --------------------
PROM_VER="2.54.1"
cd /tmp
wget -q "https://github.com/prometheus/prometheus/releases/download/v${PROM_VER}/prometheus-${PROM_VER}.linux-amd64.tar.gz"
tar xzf prometheus-${PROM_VER}.linux-amd64.tar.gz
cp prometheus-${PROM_VER}.linux-amd64/prometheus /usr/local/bin/
cp prometheus-${PROM_VER}.linux-amd64/promtool /usr/local/bin/
cp -r prometheus-${PROM_VER}.linux-amd64/consoles /etc/prometheus/
cp -r prometheus-${PROM_VER}.linux-amd64/console_libraries /etc/prometheus/

# Copier configs depuis /vagrant/configs
if [ -f /vagrant/configs/prometheus.yml ]; then
  cp /vagrant/configs/prometheus.yml /etc/prometheus/prometheus.yml
fi
if [ -f /vagrant/configs/alert.rules.yml ]; then
  cp /vagrant/configs/alert.rules.yml /etc/prometheus/alert.rules.yml
fi

cat >/etc/systemd/system/prometheus.service <<'EOF'
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=root
ExecStart=/usr/local/bin/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/var/lib/prometheus \
  --web.listen-address=0.0.0.0:9090 \
  --web.console.templates=/etc/prometheus/consoles \
  --web.console.libraries=/etc/prometheus/console_libraries

Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now prometheus

# --------------------
# Alertmanager
# --------------------
AM_VER="0.25.1"
cd /tmp
wget -q "https://github.com/prometheus/alertmanager/releases/download/v${AM_VER}/alertmanager-${AM_VER}.linux-amd64.tar.gz"
tar xzf alertmanager-${AM_VER}.linux-amd64.tar.gz
cp alertmanager-${AM_VER}.linux-amd64/alertmanager /usr/local/bin/
cp -r alertmanager-${AM_VER}.linux-amd64/templates /usr/local/alertmanager/

# Copier config alertmanager
if [ -f /vagrant/configs/alertmanager.yml ]; then
  cp /vagrant/configs/alertmanager.yml /usr/local/alertmanager/alertmanager.yml
fi

cat >/etc/systemd/system/alertmanager.service <<'EOF'
[Unit]
Description=Alertmanager
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=root
ExecStart=/usr/local/bin/alertmanager --config.file=/usr/local/alertmanager/alertmanager.yml --storage.path=/var/lib/alertmanager

Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now alertmanager

# --------------------
# Grafana (repo officiel)
# --------------------
 wget -q -O - https://packages.grafana.com/gpg.key | sudo apt-key add -
      sudo add-apt-repository "deb https://packages.grafana.com/oss/deb stable main"
      sudo apt-get update -y
      sudo apt-get install -y grafana
      sudo systemctl enable grafana-server
      sudo systemctl start grafana-server

# --------------------
# Postfix (send-only)
# --------------------
debconf-set-selections <<< "postfix postfix/mailname string monitor.mediaschool.local"
debconf-set-selections <<< "postfix postfix/main_mailer_type string 'Internet Site'"
apt-get install -y postfix

postconf -e "myhostname = monitor.mediaschool.local"
postconf -e "myorigin = /etc/mailname"
postconf -e "inet_interfaces = loopback-only"
postconf -e "mydestination = "
postconf -e "relayhost = "
systemctl restart postfix

# Permissions configs prometheus et alertmanager
chown -R root:root /etc/prometheus /usr/local/alertmanager

# Restart services pour être sûr
systemctl restart prometheus alertmanager grafana-server node_exporter || true

echo "Provision monitor finished."
