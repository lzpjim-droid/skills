---
name: java-dev-env
description: Setup a complete Java development environment with JDK 21+, Maven, Nexus (Docker Hub proxy, Maven Central mirror, Helm charts), Docker Desktop with Kubernetes, and Git. Use when setting up a Java project environment, configuring local artifact repositories, or enabling Kubernetes image/chart hosting.
compatibility: Requires macOS, Linux, or Windows with WSL2. Needs internet access for downloading JDK, Maven, Docker, Nexus, and Kubernetes tools. Requires 20GB+ free disk space.
metadata:
  version: "1.1"
  author: jimlzp
---
# Java Development Environment Setup

This skill sets up a complete Java development environment with Nexus as a local repository manager for Docker images (with Hub proxy), Helm charts, and Maven artifacts (with Central proxy).

## Prerequisites

- Internet connection for downloading tools
- 20GB+ free disk space
- macOS, Linux, or Windows with WSL2

## Workflow

### 1. Pre-Check Existing Installations

Run these commands in parallel to check what's already installed:

```bash
git --version
java -version 2>&1
javac -version 2>&1
mvn --version 2>&1
docker --version 2>&1
kubectl version --client 2>&1
df -h / | awk 'NR==2 {print $4}'
```

For Nexus status:

```bash
curl -s -o /dev/null -w "%{http_code}" http://localhost:8081/ || echo "not_running"
```

### 2. Install Missing Components

#### Git (if missing)

**macOS:**

```bash
brew install git
```

**Linux:**

```bash
sudo apt-get update && sudo apt-get install -y git
```

**Windows (WSL2):**

```bash
winget install Git.Git
```

After install, configure:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@email.com"
```

#### JDK 21 (Temurin/Adoptium)

**macOS:**

```bash
brew install --cask temurin21
```

**Linux:**

```bash
wget -qO- https://packages.adoptium.net/artifactory/api/gpg/key/public | sudo gpg --dearmor -o /usr/share/keyrings/adoptium.gpg
echo "deb [signed-by=/usr/share/keyrings/adoptium.gpg] https://packages.adoptium.net/artifactory/deb $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/adoptium.list
sudo apt-get update && sudo apt-get install -y temurin-21-jdk
```

**Windows:**

```bash
winget install EclipseAdoptium.Temurin21.JDK
```

Set JAVA_HOME:

```bash
# macOS
export JAVA_HOME=$(/usr/libexec/java_home -v 21)
echo "export JAVA_HOME=$JAVA_HOME" >> ~/.zshrc

# Linux
export JAVA_HOME=$(dirname $(dirname $(readlink -f $(which java))))
echo "export JAVA_HOME=$JAVA_HOME" >> ~/.bashrc
```

#### Maven

**macOS:**

```bash
brew install maven
```

**Linux:**

```bash
MAVEN_VERSION=3.9.6
cd /tmp && sudo wget -q https://dlcdn.apache.org/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz
sudo tar xzf apache-maven-${MAVEN_VERSION}-bin.tar.gz -C /opt
sudo ln -sf /opt/apache-maven-${MAVEN_VERSION}/bin/mvn /usr/local/bin/mvn
```

**Windows:**

```bash
winget install Apache.Maven
```

#### Docker Desktop

**macOS:**

```bash
brew install --cask docker
open --background /Applications/Docker.app
```

**Linux:**

```bash
curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
sudo sh /tmp/get-docker.sh
```

**Windows:**

```bash
winget install Docker.DockerDesktop
```

#### Kubernetes (kubectl)

**Linux:**

```bash
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

**Enable K8s in Docker Desktop:**
Docker Desktop → Settings → Kubernetes → Enable Kubernetes → Apply & Restart

### 3. Install and Configure Nexus

#### Via Docker (Recommended)

```bash
docker pull sonatype/nexus3:latest

docker run -d --name nexus \
  --restart unless-stopped \
  -p 8081:8081 \
  -p 8082:8082 \
  -p 8083:8083 \
  -p 8084:8084 \
  -v nexus-data:/nexus-data \
  sonatype/nexus3:latest

# Wait for Nexus to start (up to 2 minutes)
for i in {1..60}; do
  if curl -s -o /dev/null http://localhost:8081; then
    echo "Nexus started"
    break
  fi
  sleep 2
done

# Get admin password
docker exec nexus cat /nexus-data/admin.password
```

#### Via Installation (Alternative)

```bash
NEXUS_VERSION=3.68.1-02
cd /tmp
sudo wget -q "https://download.sonatype.com/nexus/3/nexus-${NEXUS_VERSION}-unix.tar.gz"
sudo tar xzf "nexus-${NEXUS_VERSION}-unix.tar.gz" -C /opt
sudo ln -sf /opt/nexus-${NEXUS_VERSION} /opt/nexus
```

Create Systemd Service:

```bash
sudo tee /etc/systemd/system/nexus.service > /dev/null << 'EOF'
[Unit]
Description=Nexus Repository Manager
After=network.target

[Service]
Type=forking
ExecStart=/opt/nexus/bin/nexus start
ExecStop=/opt/nexus/bin/nexus stop
User=nexus
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable nexus
sudo systemctl start nexus
```

### 4. Configure Nexus Repositories

After Nexus is running, create the required repositories:

#### Docker Hosted Registry (port 8082)

```bash
NEXUS_PWD=$(docker exec nexus cat /nexus-data/admin.password 2>/dev/null | head -1)

curl -X POST -u "admin:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/docker/hosted" \
  -d '{
    "name": "docker-hosted",
    "online": true,
    "httpPort": 8082,
    "storage": {
      "blobStoreName": "default",
      "strictContentTypeValidation": true,
      "writePolicy": "ALLOW"
    },
    "docker": {
      "v1Enabled": true,
      "forceBasicAuth": false,
      "httpPort": 8082
    }
  }'
```

#### Docker Hub Proxy (port 8083) - Mirror of Docker Hub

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
    "cleanup": {
      "policyNames": []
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

#### Docker All-in-One Group (port 8084) - Hosted + Hub Combined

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

#### Helm Charts Repository

```bash
NEXUS_PWD=$(docker exec nexus cat /nexus-data/admin.password 2>/dev/null | head -1)

curl -X POST -u "admin:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/helm/hosted" \
  -d '{
    "name": "helm-charts",
    "online": true,
    "storage": {
      "blobStoreName": "default",
      "strictContentTypeValidation": false,
      "writePolicy": "ALLOW"
    }
  }'
```

#### Maven Central Proxy (verify exists by default)

```bash
curl -u admin:admin123 http://localhost:8081/service/rest/v1/repositories | grep maven-central
```

Maven Central proxy is created by default. Verify:

```bash
curl -u admin:admin123 http://localhost:8081/service/rest/v1/repositories | python3 -c "
import sys,json
for r in json.load(sys.stdin):
    if r['format'] == 'maven2':
        print(f\"{r['name']} - {r['type']}\")
"
```

### 5. Configure Docker Insecure Registries

**macOS (Docker Desktop):**
Docker Desktop → Settings → Docker Engine → Add to config:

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

Then Apply & Restart Docker Desktop.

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

### 6. Configure Maven with Nexus Mirror

```bash
mkdir -p ~/.m2
cat > ~/.m2/settings.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<settings>
  <mirrors>
    <mirror>
      <id>nexus-maven-public</id>
      <mirrorOf>*</mirrorOf>
      <url>http://localhost:8081/repository/maven-public/</url>
    </mirror>
  </mirrors>
  <servers>
    <server>
      <id>nexus-maven-public</id>
      <username>admin</username>
      <password>admin123</password>
    </server>
    <server>
      <id>docker-hosted</id>
      <username>admin</username>
      <password>admin123</password>
    </server>
  </servers>
</settings>
EOF
```

### 7. Configure Kubernetes with Docker Registry

```bash
# Create Kubernetes secret for Nexus registry
kubectl create secret docker-registry nexus-registry \
  --docker-server=localhost:8082 \
  --docker-username=admin \
  --docker-password=admin123 \
  --docker-email=admin@local.com

# Patch default serviceaccount to use the secret
kubectl patch serviceaccount default \
  -p "{\"imagePullSecrets\":[{\"name\":\"nexus-registry\"}]}"
```

### 8. Configure Helm Repository

```bash
helm repo add local http://localhost:8081/repository/helm-charts/ --force
helm repo update
```

## Repository Structure

```
Maven Repositories:
├── maven-public      (group) → Combined view
│   ├── maven-central (proxy) → https://repo1.maven.org
│   ├── maven-releases (hosted)
│   └── maven-snapshots (hosted)

Docker Repositories:
├── docker-all   (group, port 8084) → Combined view
│   ├── docker-hosted (hosted, port 8082) → Local images
│   └── docker-hub    (proxy, port 8083) → Docker Hub mirror

Helm:
└── helm-charts (hosted)
```

## Verification

Run these to verify the setup:

```bash
git --version
java -version
mvn --version
docker --version
kubectl version --client
curl -s -o /dev/null -w "%{http_code}" http://localhost:8081/
curl -s -o /dev/null -w "%{http_code}" http://localhost:8082/v2/
curl -s -o /dev/null -w "%{http_code}" http://localhost:8083/v2/
curl -s -o /dev/null -w "%{http_code}" http://localhost:8084/v2/
```

## Usage Examples

### Pull from Docker Hub via Nexus Mirror (after Docker restart)

```bash
# Pull through Nexus (uses cached images)
docker pull localhost:8084/library/alpine:latest

# Use in Kubernetes
kubectl run myapp --image=localhost:8084/library/alpine:latest
```

### Push to Local Registry

```bash
docker tag myapp:latest localhost:8082/myapp:latest
docker push localhost:8082/myapp:latest
kubectl run myapp --image=localhost:8082/myapp:latest
```

### Push Helm Chart to Local Repo

```bash
helm package ./mychart
curl -u admin:admin123 -X POST \
  "http://localhost:8081/repository/helm-charts/" \
  -F "artifact=@mychart-*.tgz"

helm install myapp local/mychart
```

### Maven Build (uses Nexus mirror automatically)

```bash
mvn clean deploy
```

## Troubleshooting

| Issue                        | Solution                                                |
| ---------------------------- | ------------------------------------------------------- |
| Java not found               | Run `source ~/.zshrc` or restart terminal             |
| Nexus not responding         | Check container: `docker ps                             |
| Docker Hub proxy not working | Restart Docker Desktop for insecure registry changes    |
| K8s image pull failed        | Verify `kubectl get secrets nexus-registry`           |
| Maven can't download deps    | Check `~/.m2/settings.xml` exists                     |
| Docker registry refused      | Ensure insecure registries configured in Docker Desktop |

## Project-Scoped Configuration

After setup, these files are created in the project:

- `.env.java-dev` - Environment variables
- `.nexus-config` - Nexus connection settings

## Nexus Access

- URL: http://localhost:8081
- Admin password: `docker exec nexus cat /nexus-data/admin.password`
- ⚠️ Change password after first login!
