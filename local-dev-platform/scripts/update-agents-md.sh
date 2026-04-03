#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_ROOT="$(dirname "$SCRIPT_DIR")"
AGENTS_FILE="${WORKSPACE_ROOT}/../AGENTS.md"

NEXUS_CONTENT='

## Nexus Private Repositories

### Access
- URL: http://localhost:8081
- Username: admin
- Password: admin123 (CHANGE IN PRODUCTION)

### Repository Endpoints

| Type | Name | URL | Port |
|------|------|-----|------|
| Docker | docker-hosted | http://localhost:8082/repository/docker-hosted/ | 8082 |
| Docker | docker-hub | http://localhost:8083/repository/docker-hub/ | 8083 |
| Docker | docker-all | http://localhost:8088/repository/docker-all/ | 8088 |
| Maven | maven-public | http://localhost:8089/repository/maven-public/ | 8089 |
| Maven | maven-central | http://localhost:8084/repository/maven-central/ | 8084 |
| Maven | maven-hosted | http://localhost:8087/repository/maven-hosted/ | 8087 |
| PyPI | pypi-proxy | http://localhost:8085/repository/pypi-proxy/ | 8085 |
| Helm | helm-charts | http://localhost:8086/repository/helm-charts/ | 8086 |

### Usage

#### Maven
Maven is configured to use Nexus automatically via ~/.m2/settings.xml

#### pip
```bash
pip install package-name  # Uses Nexus PyPI proxy
```

#### Docker
```bash
# Pull through Nexus (cached from Docker Hub)
docker pull localhost:8088/library/alpine:latest

# Push to local registry
docker tag myapp:latest localhost:8082/myapp:latest
docker push localhost:8082/myapp:latest
```

#### Helm
```bash
helm repo add local http://localhost:8086/repository/helm-charts/
helm install myapp local/mychart
```
'

if [ ! -f "$AGENTS_FILE" ]; then
    echo "Error: AGENTS.md not found at $AGENTS_FILE"
    exit 1
fi

if grep -q "Nexus Private Repositories" "$AGENTS_FILE"; then
    echo "Nexus config already exists in AGENTS.md, skipping update"
    exit 0
fi

echo "$NEXUS_CONTENT" >> "$AGENTS_FILE"
echo "Updated AGENTS.md with Nexus configuration"