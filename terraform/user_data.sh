#!/bin/bash
# Runs once, as root, on the first boot. No secrets belong in this file.
set -euxo pipefail

fallocate -l 2G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo "/swapfile none swap sw 0 0" >> /etc/fstab

apt-get update
apt-get install -y docker.io nginx apache2-utils
usermod -aG docker ubuntu
snap install aws-cli --classic

cat > /usr/local/bin/deploy-inventory << 'SCRIPT'
#!/bin/bash
# Usage: deploy-inventory [image-tag]
set -euo pipefail
export PATH="$PATH:/snap/bin"
TAG="${1:-v1}"
REGION=ap-southeast-2
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
REGISTRY="$ACCOUNT.dkr.ecr.$REGION.amazonaws.com"
IMAGE="$REGISTRY/inventory-api:$TAG"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"
docker pull "$IMAGE"
docker rm -f inventory-api 2>/dev/null || true
docker run -d --name inventory-api --restart unless-stopped --log-driver=awslogs --log-opt awslogs-region=ap-southeast-2 --log-opt awslogs-group=/inventory/api --log-opt awslogs-stream=inventory-api \
  -p 127.0.0.1:8080:8080 --env-file /home/ubuntu/inventory.env "$IMAGE"
SCRIPT
chmod +x /usr/local/bin/deploy-inventory

# Password protected from the start: nothing is readable until .htpasswd exists
cat > /etc/nginx/sites-available/inventory << 'NGINX'
server {
    listen 80;
    server_name _;

    location / {
        auth_basic "Inventory API";
        auth_basic_user_file /etc/nginx/.htpasswd;
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINX
ln -s /etc/nginx/sites-available/inventory /etc/nginx/sites-enabled/inventory
rm /etc/nginx/sites-enabled/default
nginx -t
systemctl reload nginx
