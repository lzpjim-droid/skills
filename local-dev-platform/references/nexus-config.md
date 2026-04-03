# Nexus Configuration Reference

## Repository Endpoints

### Docker Repositories

| Repository | URL | Port | Purpose |
|------------|-----|------|---------|
| docker-hosted | `http://localhost:8082/repository/docker-hosted/` | 8082 | Push/pull local images |
| docker-hub | `http://localhost:8083/repository/docker-hub/` | 8083 | Docker Hub mirror (proxy) |
| docker-all | `http://localhost:8088/repository/docker-all/` | 8088 | Combined (hosted + hub) |

### Maven Repositories

| Repository | URL | Port | Purpose |
|------------|-----|------|---------|
| maven-public | `http://localhost:8089/repository/maven-public/` | 8089 | Maven group (central + hosted) |
| maven-central | `http://localhost:8084/repository/maven-central/` | 8084 | Maven Central proxy |
| maven-hosted | `http://localhost:8087/repository/maven-hosted/` | 8087 | Hosted releases |

### PyPI Repositories

| Repository | URL | Port | Purpose |
|------------|-----|------|---------|
| pypi-proxy | `http://localhost:8085/repository/pypi-proxy/` | 8085 | PyPI mirror (proxy) |

### Helm Repositories

| Repository | URL | Port | Purpose |
|------------|-----|------|---------|
| helm-charts | `http://localhost:8086/repository/helm-charts/` | 8086 | Hosted Helm charts |

## Default Credentials

- Username: `admin`
- Password: Run `docker exec nexus cat /nexus-data/admin.password`

**Important:** Change the admin password after first login at http://localhost:8081

## Docker Registry Configuration

### Insecure Registry Configuration

For local development, Docker must be configured to allow insecure access to Nexus registries:

**macOS (Docker Desktop):**
1. Docker Desktop → Settings → Docker Engine
2. Add to JSON config:
```json
{
  "insecure-registries": [
    "localhost:8082",
    "localhost:8083",
    "localhost:8088"
  ]
}
```
3. Click Apply & Restart

**WSL2 (Linux):**
```bash
sudo tee /etc/docker/daemon.json > /dev/null << 'EOF'
{
  "insecure-registries": [
    "localhost:8082",
    "localhost:8083",
    "localhost:8088"
  ]
}
EOF
sudo systemctl restart docker
```

## Client Configuration

### Maven (~/.m2/settings.xml)

```xml
<mirrors>
  <mirror>
    <id>nexus-maven-public</id>
    <mirrorOf>*</mirrorOf>
    <url>http://localhost:8089/repository/maven-public/</url>
  </mirror>
</mirrors>
```

### pip

**Option 1: pip.conf**
```ini
[global]
index-url = http://localhost:8085/repository/pypi-proxy/simple
trusted-host = localhost
```

**Option 2: Environment variables**
```bash
export PIP_INDEX_URL=http://localhost:8085/repository/pypi-proxy/simple
export PIP_TRUSTED_HOST=localhost
```

### Helm

```bash
helm repo add local http://localhost:8086/repository/helm-charts/
```

## Nexus API Examples

### List all repositories
```bash
curl -u admin:admin123 http://localhost:8081/service/rest/v1/repositories | python3 -c "
import sys,json
for r in json.load(sys.stdin):
    port = r.get('docker', {}).get('httpPort', '')
    port_str = f' (port {port})' if port else ''
    print(f\"{r['name']} ({r['format']}) - {r['type']}{port_str}\")
"
```

### Upload a Maven artifact
```bash
curl -u admin:admin123 -X PUT \
  "http://localhost:8087/repository/maven-hosted/com/example/artifact/1.0/artifact-1.0.jar" \
  --data-binary @target/artifact-1.0.jar
```

### Upload a Helm chart
```bash
curl -u admin:admin123 -X POST \
  "http://localhost:8086/repository/helm-charts/" \
  -F "artifact=@mychart-0.1.0.tgz"
```

### Search components
```bash
curl -u admin:admin123 \
  "http://localhost:8081/service/rest/v1/search?keyword=spring"
```

## Nexus Data Directory

Docker container: `/nexus-data`

Important paths:
- `/nexus-data/admin.password` - Initial admin password
- `/nexus-data/log/` - Nexus logs
- `/nexus-data/blobs/` - Blob storage

## Troubleshooting

### PyPI proxy returns error
- Verify Nexus is running: `curl http://localhost:8085/`
- Check repository status in Nexus UI
- Ensure `trusted-host = localhost` in pip.conf

### Docker Hub proxy returns 000 or connection refused
- Ensure Docker restarted after insecure-registries update
- Check if port 8083/8088 is accessible: `curl http://localhost:8083/v2/`

### Images not caching from Docker Hub
- First pull goes through to Docker Hub (may be slow)
- Subsequent pulls are served from Nexus cache