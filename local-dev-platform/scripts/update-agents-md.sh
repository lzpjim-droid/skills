#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_ROOT="$(dirname "$SCRIPT_DIR")"
WORKSPACE_AGENTS="${WORKSPACE_ROOT}/../AGENTS.md"
GLOBAL_AGENTS="${HOME}/.agents/AGENTS.md"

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

if [ ! -f "$WORKSPACE_AGENTS" ]; then
    echo "Error: AGENTS.md not found at $WORKSPACE_AGENTS"
    exit 1
fi

update_agents_md() {
    local agents_file="$1"
    
    if grep -q "Nexus Private Repositories" "$agents_file" 2>/dev/null; then
        echo "Nexus config already exists in $(basename "$agents_file"), skipping"
        return 1
    fi
    
    echo "$NEXUS_CONTENT" >> "$agents_file"
    echo "Updated $(basename "$agents_file") with Nexus configuration"
    return 0
}

echo "Where do you want to update AGENTS.md?"
echo "1) Workspace (jim-skills/AGENTS.md)"
echo "2) Global (~/.agents/AGENTS.md)"
echo "3) Both"
read -p "Enter choice [1-3]: " choice

case "$choice" in
    1)
        update_agents_md "$WORKSPACE_AGENTS"
        ;;
    2)
        mkdir -p "${HOME}/.agents"
        if [ -f "$GLOBAL_AGENTS" ]; then
            cp "$WORKSPACE_AGENTS" "$GLOBAL_AGENTS" 2>/dev/null || echo "$NEXUS_CONTENT" > "$GLOBAL_AGENTS"
        else
            echo "$NEXUS_CONTENT" > "$GLOBAL_AGENTS"
        fi
        echo "Updated ~/.agents/AGENTS.md"
        ;;
    3|"")
        update_agents_md "$WORKSPACE_AGENTS"
        mkdir -p "${HOME}/.agents"
        if [ -f "$GLOBAL_AGENTS" ]; then
            cp "$WORKSPACE_AGENTS" "$GLOBAL_AGENTS"
        else
            cp "$WORKSPACE_AGENTS" "$GLOBAL_AGENTS"
        fi
        echo "Updated both workspace and ~/.agents/AGENTS.md"
        ;;
    *)
        echo "Invalid choice"
        exit 1
        ;;
esac
