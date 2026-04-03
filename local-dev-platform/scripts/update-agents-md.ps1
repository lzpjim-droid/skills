$ErrorActionPreference = "Stop"

$WorkspaceRoot = Split-Path -Parent $PSScriptRoot
$AgentsFile = Join-Path $WorkspaceRoot "AGENTS.md"

$NexusContent = @"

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
"@

if (-not (Test-Path $AgentsFile)) {
    Write-Error "AGENTS.md not found at $AgentsFile"
}

if (Select-String -Path $AgentsFile -Pattern "Nexus Private Repositories" -Quiet) {
    Write-Host "Nexus config already exists in AGENTS.md, skipping update"
    exit 0
}

Add-Content -Path $AgentsFile -Value $NexusContent
Write-Host "Updated AGENTS.md with Nexus configuration"