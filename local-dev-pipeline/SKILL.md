---
name: local-dev-pipeline
description: CI/CD pipeline for Java projects - build, test, release, deploy. Build runs mvn compile/package/install, test runs mvn test, release builds Docker image and Helm chart then uploads to Nexus, deploy uses helm upgrade/install to K8s. Use when building and deploying Java applications to local K8s.
compatibility: Requires Git, Maven, Docker, kubectl, Helm, and Nexus running on localhost:8081-8088.
metadata:
  version: "1.1"
  author: jimlzp
---

# Local Dev Pipeline

This skill executes a CI/CD pipeline for Java projects: build → test → release → deploy.

## Prerequisites

- Git repository with pom.xml
- Dockerfile in project root
- Helm chart in `chart/` or `helm/` directory
- Maven, Docker, kubectl, Helm installed
- Nexus running (ports 8081-8088)

## Pre-Check

```bash
git --version
mvn --version
docker --version
kubectl version --client
helm version
curl -s -o /dev/null -w "%{http_code}" http://localhost:8081/
```

## Pipeline Stages

### 1. Build Stage

Compiles, packages, and installs the Java project:

```bash
mvn clean compile package install -DskipTests
```

Artifacts: `target/*.jar`

### 2. Test Stage

Runs unit tests:

```bash
mvn test
```

Fails pipeline if tests fail.

### 3. Release Stage

In order:
1. Build Docker image tagged with git short commit ID
2. Push to Nexus docker-hosted repository (port 8082)
3. Package Helm chart
4. Upload to Nexus helm-charts repository (port 8086)

```bash
GIT_COMMIT=$(git rev-parse --short HEAD)
IMAGE_NAME="${DOCKER_REGISTRY:-localhost:8082}/${APP_NAME}:${GIT_COMMIT}"

# Build and push Docker
docker build -t $IMAGE_NAME .
docker tag $IMAGE_NAME ${DOCKER_REGISTRY:-localhost:8082}/${APP_NAME}:latest
docker push ${DOCKER_REGISTRY:-localhost:8082}/${APP_NAME}:${GIT_COMMIT}
docker push ${DOCKER_REGISTRY:-localhost:8082}/${APP_NAME}:latest

# Package and upload Helm chart
helm package chart/ || helm package helm/
helm chartsave .
curl -u "${NEXUS_USER:-admin}:${NEXUS_PWD:-admin123}" \
  -X POST "http://localhost:8081/service/rest/v1/artifact/content" \
  -H "Content-Type: multipart/form-data" \
  -F "maven2.asset1=@${APP_NAME}-${GIT_COMMIT}.tgz"

# Update Helm repo index
helm repo index . --url http://localhost:8086/repository/helm-charts/
curl -u "${NEXUS_USER:-admin}:${NEXUS_PWD:-admin123}" \
  -X PUT "http://localhost:8081/repository/helm-charts/index.yaml" \
  -H "Content-Type: application/yaml" \
  -d @index.yaml
```

### 4. Deploy Stage

Deploys to Kubernetes using Helm:

```bash
RELEASE_NAME="${APP_NAME}"
NAMESPACE="${NAMESPACE:-default}"

# Check if release exists
if helm list -n $NAMESPACE | grep -q "^${RELEASE_NAME}"; then
    echo "Upgrading release $RELEASE_NAME"
    helm upgrade $RELEASE_NAME ./chart \
      --namespace $NAMESPACE \
      --set image.tag=$GIT_COMMIT \
      --set image.repository=${DOCKER_REGISTRY:-localhost:8082}/${APP_NAME}
else
    echo "Installing release $RELEASE_NAME"
    helm install $RELEASE_NAME ./chart \
      --namespace $NAMESPACE \
      --set image.tag=$GIT_COMMIT \
      --set image.repository=${DOCKER_REGISTRY:-localhost:8082}/${APP_NAME}
fi
```

## Environment Variables

| Variable | Default | Description |
| -------- | ------- | ----------- |
| `APP_NAME` | (required) | Application name |
| `DOCKER_REGISTRY` | localhost:8082 | Docker registry |
| `NAMESPACE` | default | K8s namespace |
| `NEXUS_USER` | admin | Nexus username |
| `NEXUS_PWD` | admin123 | Nexus password |
| `HELM_CHART_PATH` | ./chart or ./helm | Helm chart location |

## Usage

### Run All Stages

```bash
export APP_NAME=myapp
export NEXUS_PWD=admin123
./local-dev-pipeline/scripts/pipeline.sh all
```

### Run Single Stage

```bash
./local-dev-pipeline/scripts/pipeline.sh build
./local-dev-pipeline/scripts/pipeline.sh test
./local-dev-pipeline/scripts/pipeline.sh release
./local-dev-pipeline/scripts/pipeline.sh deploy
```

### Run Multiple Stages

```bash
./local-dev-pipeline/scripts/pipeline.sh build test
```

Each stage stops on exception (any error exits the script).

### Manual Stages

```bash
# Build
mvn clean compile package install -DskipTests

# Test
mvn test

# Release
GIT_COMMIT=$(git rev-parse --short HEAD)
docker build -t localhost:8082/$APP_NAME:$GIT_COMMIT .
docker push localhost:8082/$APP_NAME:$GIT_COMMIT

# Deploy
helm upgrade --install $APP_NAME ./chart --set image.tag=$GIT_COMMIT
```

## Verification

```bash
# Check build artifacts
ls -la target/*.jar

# Check Docker image
curl -s http://localhost:8082/v2/${APP_NAME}/tags/list

# Check Helm chart
helm search repo $APP_NAME

# Check K8s deployment
kubectl get pods -n default -l app=$APP_NAME
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Maven build fails | Check pom.xml and Java version |
| Docker build fails | Check Dockerfile exists and is valid |
| Nexus push fails | Check credentials and repository exists |
| Helm install fails | Check chart/ directory exists, verify k8s connection |
| Image pull fails | Ensure imagePullSecret configured in K8s |
