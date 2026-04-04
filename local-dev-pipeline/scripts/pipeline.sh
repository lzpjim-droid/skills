#!/bin/bash
set -e

APP_NAME="${APP_NAME:-myapp}"
DOCKER_REGISTRY="${DOCKER_REGISTRY:-localhost:8082}"
NAMESPACE="${NAMESPACE:-default}"
NEXUS_USER="${NEXUS_USER:-admin}"
NEXUS_PWD="${NEXUS_PWD:-admin123}"
HELM_CHART_PATH="${HELM_CHART_PATH:-}"

if [ -d "chart" ]; then
    HELM_CHART_PATH="chart"
elif [ -d "helm" ]; then
    HELM_CHART_PATH="helm"
fi

if [ -z "$HELM_CHART_PATH" ] || [ ! -d "$HELM_CHART_PATH" ]; then
    echo "Error: Helm chart not found in chart/ or helm/"
    exit 1
fi

echo "=== Pipeline Configuration ==="
echo "APP_NAME: $APP_NAME"
echo "DOCKER_REGISTRY: $DOCKER_REGISTRY"
echo "NAMESPACE: $NAMESPACE"
echo "HELM_CHART_PATH: $HELM_CHART_PATH"
echo ""

GIT_COMMIT=$(git rev-parse --short HEAD)
IMAGE_TAG="${GIT_COMMIT}"
echo "GIT_COMMIT: $GIT_COMMIT"

echo ""
echo "=== Stage 1: Build ==="
mvn clean compile package install -DskipTests

echo ""
echo "=== Stage 2: Test ==="
mvn test

echo ""
echo "=== Stage 3: Release ==="

echo "--- Building Docker image ---"
docker build -t ${DOCKER_REGISTRY}/${APP_NAME}:${IMAGE_TAG} .
docker tag ${DOCKER_REGISTRY}/${APP_NAME}:${IMAGE_TAG} ${DOCKER_REGISTRY}/${APP_NAME}:latest

echo "--- Pushing to Nexus ---"
docker push ${DOCKER_REGISTRY}/${APP_NAME}:${IMAGE_TAG}
docker push ${DOCKER_REGISTRY}/${APP_NAME}:latest

echo "--- Packaging Helm chart ---"
helm package $HELM_CHART_PATH -d /tmp

CHART_FILE=$(ls /tmp/*.tgz 2>/dev/null | head -1)
if [ -z "$CHART_FILE" ]; then
    echo "Error: Helm chart package not found"
    exit 1
fi

echo "--- Uploading to Nexus Helm repo ---"
curl -u "${NEXUS_USER}:${NEXUS_PWD}" \
    -X POST "http://localhost:8081/service/rest/v1/artifact/content" \
    -H "Content-Type: multipart/form-data" \
    -F "maven2.asset1=@${CHART_FILE}"

rm -f /tmp/*.tgz

echo ""
echo "=== Stage 4: Deploy ==="

if helm list -n $NAMESPACE 2>/dev/null | grep -q "^${APP_NAME}"; then
    echo "Upgrading release $APP_NAME"
    helm upgrade $APP_NAME ./$HELM_CHART_PATH \
        --namespace $NAMESPACE \
        --set image.tag=$IMAGE_TAG \
        --set image.repository=${DOCKER_REGISTRY}/${APP_NAME}
else
    echo "Installing release $APP_NAME"
    helm install $APP_NAME ./$HELM_CHART_PATH \
        --namespace $NAMESPACE \
        --set image.tag=$IMAGE_TAG \
        --set image.repository=${DOCKER_REGISTRY}/${APP_NAME}
fi

echo ""
echo "=== Pipeline Complete ==="
echo "Image: ${DOCKER_REGISTRY}/${APP_NAME}:${IMAGE_TAG}"
echo "Release: $APP_NAME in namespace $NAMESPACE"
