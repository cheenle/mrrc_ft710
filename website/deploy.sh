#!/bin/bash
# MRRC FT-710 Website — Deploy to www.vlsc.net/mrrc_ft710/
#
# ARCHIVED 2026-09-12. This project was merged into MRRC Modern and the site
# now 301-redirects to /mrrc_modern/. Deployment is disabled below.
set -e

# ── Archive guard ──────────────────────────────────────────────────────────
# The live site is gone: nginx `location ^~ /mrrc_ft710/` returns 301 to
# /mrrc_modern/, the server directory has been deleted, and the GitHub repo is
# archived read-only. Deploying here would resurrect a site nothing links to.
# Comment out the guard only for an emergency hotfix that cannot wait for a
# merge into mrrc_modern.
echo "This project is archived (2026-09-12) and merged into MRRC Modern."
echo "  Successor: https://github.com/cheenle/mrrc_modern"
echo "  Live site: https://www.vlsc.net/mrrc_modern/"
echo ""
echo "Deployment is disabled. To ship an emergency hotfix, comment out this guard."
exit 1
# ──────────────────────────────────────────────────────────────────────────

# Configuration
LOCAL_DIR="/Users/cheenle/HAM/mrrc_ft710/website"
REMOTE_HOST="www.vlsc.net"
REMOTE_USER="cheenle"
REMOTE_WEBROOT="/var/www/vlsc.net/mrrc_ft710"
BACKUP_DIR="/var/tmp/mrrc_ft710_backup_$(date +%Y%m%d_%H%M%S)"

echo "=========================================="
echo "MRRC FT-710 Website Deployment"
echo "=========================================="
echo ""

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [ ! -d "$LOCAL_DIR" ]; then
    echo -e "${RED}Error: Local directory not found: $LOCAL_DIR${NC}"
    exit 1
fi

echo "Local directory: $LOCAL_DIR"
echo "Remote host: $REMOTE_HOST"
echo "Remote path: $REMOTE_WEBROOT"
echo ""

cd "$LOCAL_DIR"

echo "Checking required files..."
REQUIRED_FILES=(
    "index.html"
    "zh/index.html"
    "css/scope.css"
    "css/mrrc_ft710.scope.css"
    "js/scope.js"
    "images/qr-wechat-group.jpg"
    "sdd.html"
    "zh/sdd.html"
    "sdd/index.html"
    "sdd/01-executive-summary.html"
    "sdd/15-ptt-safety-architecture.html"
    "images/IMG_8888.PNG"
    "downloads/MRRC-FT710-Setup.exe"
    "downloads/MRRC-FT710-v1.8.0-Windows-x64-Setup.exe"
)
for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -f "$file" ]; then
        echo -e "${RED}Error: Required file missing: $file${NC}"
        exit 1
    fi
    echo -e "${GREEN}✓${NC} $file"
done
echo ""

DEPLOY_PACKAGE="/tmp/mrrc_ft710_website_$(date +%Y%m%d_%H%M%S).tar.gz"
tar -czf "$DEPLOY_PACKAGE" --exclude='deploy.sh' --exclude='.DS_Store' -C "$LOCAL_DIR" .
echo -e "${GREEN}✓${NC} Package created: $DEPLOY_PACKAGE"
echo ""

echo "This will:"
echo "  1. Backup current site"
echo "  2. Upload new files to $REMOTE_WEBROOT"
echo "  3. Set permissions and reload nginx"
echo ""

read -p "Continue with deployment? (y/N): " confirm
if [[ $confirm != [yY] ]]; then
    echo "Deployment cancelled."
    rm "$DEPLOY_PACKAGE"
    exit 0
fi

ssh "$REMOTE_USER@$REMOTE_HOST" << 'EOF'
    set -e
    if [ -d "/var/www/vlsc.net/mrrc_ft710" ] && [ "$(ls -A /var/www/vlsc.net/mrrc_ft710 2>/dev/null)" ]; then
        sudo mkdir -p /var/tmp
        # downloads/ and videos/ are server-managed binaries no HTML deploy touches,
        # but they are ~120-140MB of the site: a full cp -r per release piled 1.7G/2.0G
        # into /var/tmp, which is never reaped. Same fix mrrc_modern already ships.
        sudo rsync -a --exclude='downloads' --exclude='videos' \
            /var/www/vlsc.net/mrrc_ft710/ \
            /var/tmp/mrrc_ft710_backup_$(date +%Y%m%d_%H%M%S)/
        # retention: keep the 3 newest (|| true: none exist on the first deploy)
        ls -1dt /var/tmp/mrrc_ft710_backup_* 2>/dev/null | tail -n +4 \
            | xargs -r -d '\n' sudo rm -rf || true
        echo "Backup created."
    fi
    # Clear any stale/partial deploy packages before the fresh one is scp'd,
    # so the extract glob below always matches exactly one archive (a leftover
    # truncated package once made tar abort with "unexpected end of file").
    sudo rm -f /var/tmp/mrrc_ft710_website_*.tar.gz
    sudo mkdir -p /var/www/vlsc.net/mrrc_ft710
    sudo chown -R www-data:www-data /var/www/vlsc.net/mrrc_ft710
    sudo chmod -R 755 /var/www/vlsc.net/mrrc_ft710
EOF

scp "$DEPLOY_PACKAGE" "$REMOTE_USER@$REMOTE_HOST:/var/tmp/"

ssh "$REMOTE_USER@$REMOTE_HOST" << 'EOF'
    set -e
    sudo tar -xzf "/var/tmp/mrrc_ft710_website_"*.tar.gz -C /var/www/vlsc.net/mrrc_ft710 --overwrite
    sudo chown -R www-data:www-data /var/www/vlsc.net/mrrc_ft710
    sudo chmod -R 755 /var/www/vlsc.net/mrrc_ft710
    find /var/www/vlsc.net/mrrc_ft710 -type f -name "*.html" -exec sudo chmod 644 {} \;
    find /var/www/vlsc.net/mrrc_ft710 -type f -name "*.css" -exec sudo chmod 644 {} \;
    find /var/www/vlsc.net/mrrc_ft710 -type f -name "*.js" -exec sudo chmod 644 {} \; 2>/dev/null || true
    find /var/www/vlsc.net/mrrc_ft710/downloads -type f -name "*.exe" -exec sudo chmod 644 {} \;
    rm -f "/var/tmp/mrrc_ft710_website_"*.tar.gz
    sudo nginx -t
    sudo systemctl reload nginx
    echo ""
    echo "MRRC FT-710 deployment complete!"
    echo "URL: https://www.vlsc.net/mrrc_ft710/"
EOF

rm -f "$DEPLOY_PACKAGE"

echo ""
echo -e "${GREEN}Deployment Complete!${NC}"
echo "https://www.vlsc.net/mrrc_ft710/"
echo ""
echo "Rollback: ssh $REMOTE_USER@$REMOTE_HOST"
echo "  # Restore this site only. The DocumentRoot is shared: rm -rf on it would"
echo "  # destroy the portal and every other sub-site. rsync-merge keeps downloads/."
echo "  B=\$(ls -1dt /var/tmp/mrrc_ft710_backup_* | head -1)"
echo "  sudo rsync -a \$B/ $REMOTE_WEBROOT/mrrc_ft710/"
