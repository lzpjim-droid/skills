# Nexus Configuration Reference

## Repository Endpoints

### Docker Repositories

| Repository | URL | Port | Purpose |
|------------|-----|------|---------|
| docker-hosted | `http://localhost:8082/repository/docker-hosted/` | 8082 | Push/pull local images |
| docker-hub | `http://localhost:8083/repository/docker-hub/` | 8083 | Docker Hub mirror (proxy) |
| docker-all | `http://localhost:8084/repository/docker-all/` | 8084 | Combined (hosted + hub) |

### Maven Repositories

| Repository | URL | Purpose |
|------------|-----|---------|
| maven-public | `http://localhost:8081/repository/maven-public/` | Group (Central + Releases + Snapshots) |
| maven-central | `http://localhost:8081/repository/maven-central/` | Maven Central proxy |
| maven-releases | `http://localhost:8081/repository/maven-releases/` | Hosted releases |
| maven-snapshots | `http://localhost:8081/repository/maven-snapshots/` | Hosted snapshots |

### Helm Repositories

| Repository | URL | Purpose |
|------------|-----|---------|
| helm-charts | `http://localhost:8081/repository/helm-charts/` | Hosted Helm charts |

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
    "localhost:5001",
    "localhost:8082",
    "localhost:8083",
    "localhost:8084"
  ]
}
```
3. Click Apply & Restart

**Linux:**
```bash
sudo tee /etc/docker/daemon.json > /dev/null << 'EOF'
{
  "insecure-registries": [
    "localhost:5001",
    "localhost:8082",
    "localhost:8083",
    "localhost:8084"
  ]
}
EOF
sudo systemctl restart docker
```

## Kubernetes Image Pull

For Kubernetes to pull images from local registries:

```bash
# Verify kubectl context
kubectl config get-contexts

# Create registry secret
kubectl create secret docker-registry nexus-registry \
  --docker-server=localhost:8082 \
  --docker-username=admin \
  --docker-password=admin123 \
  --docker-email=admin@local.com

# Patch default serviceaccount
kubectl patch serviceaccount default \
  -p "{\"imagePullSecrets\":[{\"name\":\"nexus-registry\"}]}"
```

### Pull Images via Nexus Docker Hub Proxy

After configuring insecure registries:

```bash
# Pull from Docker Hub through Nexus cache
docker pull localhost:8084/library/alpine:latest

# Use in Kubernetes
kubectl run myapp --image=localhost:8084/library/alpine:latest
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

### Create Docker Hub Proxy Repository
```bash
NEXUS_PWD=$(docker exec nexus cat /nexus-data/admin.password 2>/dev/null | head -1)

curl -X POST -u "admin:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/docker/proxy" \
  -d '{
    "name": "docker-hub",
    "online": true,
    "httpPort": 8083,
    "storage": {
      "blobStoreName": "default",
      "strictContentTypeValidation": true,
      "writePolicy": "ALLOW_ONCE"
    },
    "docker": {
      "v1Enabled": true,
      "forceBasicAuth": true,
      "httpPort": 8083
    },
    "dockerProxy": {
      "indexType": "HUB",
      "indexUrl": "https://registry-1.docker.io"
    },
    "httpClient": {
      "blocked": false,
      "autoBlock": true
    },
    "negativeCache": {
      "enabled": true,
      "timeToLive": 1440
    },
    "proxy": {
      "remoteUrl": "https://registry-1.docker.io",
      "contentMaxAge": 1440,
      "metadataMaxAge": 1440
    }
  }'
```

### Create Docker Group Repository
```bash
NEXUS_PWD=$(docker exec nexus cat /nexus-data/admin.password 2>/dev/null | head -1)

curl -X POST -u "admin:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/docker/group" \
  -d '{
    "name": "docker-all",
    "online": true,
    "httpPort": 8084,
    "storage": {
      "blobStoreName": "default",
      "strictContentTypeValidation": true
    },
    "group": {
      "memberNames": ["docker-hosted", "docker-hub"]
    },
    "docker": {
      "v1Enabled": true,
      "forceBasicAuth": true,
      "httpPort": 8084
    }
  }'
```

### Delete a repository
```bash
curl -X DELETE -u admin:admin123 \
  "http://localhost:8081/service/rest/v1/repositories/docker-hosted"
```

### Upload artifacts via API

**Maven:**
```bash
curl -u admin:admin123 -X PUT \
  "http://localhost:8081/repository/maven-releases/com/example/artifact/1.0/artifact-1.0.jar" \
  --data-binary @target/artifact-1.0.jar
```

**Docker:**
```bash
docker tag myimage:latest localhost:8082/myimage:latest
docker push localhost:8082/myimage:latest
```

**Helm:**
```bash
curl -u admin:admin123 -X POST \
  "http://localhost:8081/repository/helm-charts/" \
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

## Performance Tuning

### JVM Options (Docker)
When running via Docker, pass JVM options via environment:
```bash
docker run -d --name nexus \
  -e INSTALL4J_ADD_VM_PARAMS="-Xms2703m -Xmx2703m" \
  ...
```

### Cleanup Policies

Create cleanup policies to automatically remove old snapshots:
```bash
curl -X POST -u admin:admin123 \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/cleanup-policies" \
  -d '{
    "name": "snapshots-cleanup",
    "format": "maven",
    "criteria": {
      "lastDownloaded": 30,
      "lastPulled": null,
      "regex": ".*-SNAPSHOT.*"
    }
  }'
```

## Troubleshooting

### Docker Hub proxy returns 000 or connection refused
- Ensure Docker Desktop restarted after insecure-registries update
- Check if port 8083/8084 is accessible: `curl http://localhost:8083/v2/`

### Images not caching from Docker Hub
- First pull goes through to Docker Hub (may be slow)
- Subsequent pulls are served from Nexus cache

### Authentication issues with Docker Hub proxy
- Anonymous access is supported for public images
- For private images, configure Docker Hub credentials in Nexus
