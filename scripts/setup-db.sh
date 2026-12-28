#!/usr/bin/env bash
# Installs PostgreSQL (Ubuntu) and creates the local dev database and user.
# Run:  bash scripts/setup-db.sh
set -e

sudo apt update
sudo apt install -y postgresql postgresql-contrib

# On WSL without systemd, start the service manually
sudo service postgresql start || true

sudo -u postgres psql -tc "SELECT 1 FROM pg_roles WHERE rolname='inventory_user'" | grep -q 1 || \
  sudo -u postgres psql -c "CREATE USER inventory_user WITH PASSWORD 'inventory_pass';"

sudo -u postgres psql -tc "SELECT 1 FROM pg_database WHERE datname='inventory_db'" | grep -q 1 || \
  sudo -u postgres psql -c "CREATE DATABASE inventory_db OWNER inventory_user;"

echo "Database ready: inventory_db (user: inventory_user)"
