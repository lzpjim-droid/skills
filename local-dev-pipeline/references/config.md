# Pipeline Configuration Reference

## Environment Variables

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `APP_NAME` | Yes | - | Application name for Docker image and Helm release |
| `DOCKER_REGISTRY` | No | localhost:8082 | Docker registry to push images |
| `NAMESPACE` | No | default | Kubernetes namespace |
| `NEXUS_USER` | No | admin | Nexus repository manager username |
| `NEXUS_PWD` | No | admin123 | Nexus repository manager password |
| `HELM_CHART_PATH` | No | auto-detect | Path to Helm chart (chart/ or helm/) |

## Nexus Repository Endpoints

| Type | Name | URL | Port |
|------|------|-----|------|
| Docker | docker-hosted | http://localhost:8082/repository/docker-hosted/ | 8082 |
| Helm | helm-charts | http://localhost:8086/repository/helm-charts/ | 8086 |

## Expected Project Structure

```
project/
├── pom.xml              # Maven project
├── Dockerfile           # Docker image build
├── chart/               # Helm chart (or helm/)
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/
└── src/                 # Java source
```

## Helm Chart Values

The pipeline passes these values to Helm:

```yaml
image:
  repository: ${DOCKER_REGISTRY}/${APP_NAME}
  tag: ${GIT_COMMIT}
```

## Git Commit Tagging

The pipeline tags artifacts with the git short commit ID:

```bash
GIT_COMMIT=$(git rev-parse --short HEAD)
# Example: abc1234
```

## Pipeline Flow

```
1. Build     → mvn clean compile package install -DskipTests
2. Test      → mvn test
3. Release   → docker build → docker push → helm package → curl to Nexus
4. Deploy    → helm upgrade (or install if first time)
```

## Verification Commands

```bash
# Check build output
ls target/*.jar

# Check Docker image in Nexus
curl -s http://localhost:8082/v2/${APP_NAME}/tags/list

# Check Helm chart in Nexus
curl -s http://localhost:8086/repository/helm-charts/index.yaml

# Check K8s deployment
kubectl get pods -n ${NAMESPACE} -l app=${APP_NAME}

# Check Helm release
helm list -n ${NAMESPACE}
```
