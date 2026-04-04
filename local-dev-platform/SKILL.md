---
name: local-dev-platform
description: Setup a local development platform with Git, Java 21+, Maven 3.9+, Docker Desktop with K8s, and Nexus as private repositories for Maven, PyPI, Docker, and Helm. Use when setting up a local development environment with private artifact mirrors.
compatibility: Requires macOS or WSL2 (Linux). Needs internet access for downloading tools. Requires 20GB+ free disk space.
metadata:
  version: "1.1"
  author: jimlzp
---

# Local Development Platform Setup

This skill sets up a complete local development environment with Nexus as a unified repository manager for multiple package ecosystems.

## Prerequisites

- macOS or WSL2 (Linux)
- Internet connection for downloading tools
- 20GB+ free disk space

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

#### Git

**macOS:**
```bash
brew install git
```

**WSL2 (Ubuntu):**
```bash
sudo apt-get update && sudo apt-get install -y git
```

Configure:
```bash
git config --global user.name "Your Name"
git config --global user.email "you@email.com"
```

#### JDK 21 (Temurin/Adoptium)

**macOS:**
```bash
brew install --cask temurin21
```

**WSL2:**
```bash
wget -qO- https://packages.adoptium.net/artifactory/api/gpg/key/public | sudo gpg --dearmor -o /usr/share/keyrings/adoptium.gpg
echo "deb [signed-by=/usr/share/keyrings/adoptium.gpg] https://packages.adoptium.net/artifactory/deb $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/adoptium.list
sudo apt-get update && sudo apt-get install -y temurin-21-jdk
```

Set JAVA_HOME:

```bash
# macOS
export JAVA_HOME=$(/usr/libexec/java_home -v 21)
echo "export JAVA_HOME=$JAVA_HOME" >> ~/.zshrc

# WSL2
export JAVA_HOME=$(dirname $(dirname $(readlink -f $(which java))))
echo "export JAVA_HOME=$JAVA_HOME" >> ~/.bashrc
```

#### Maven 3.9+

**macOS:**
```bash
brew install maven
```

**WSL2:**
```bash
MAVEN_VERSION=3.9.6
cd /tmp && sudo wget -q https://dlcdn.apache.org/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz
sudo tar xzf apache-maven-${MAVEN_VERSION}-bin.tar.gz -C /opt
sudo ln -sf /opt/apache-maven-${MAVEN_VERSION}/bin/mvn /usr/local/bin/mvn
```

#### Docker Desktop

**macOS:**
```bash
brew install --cask docker
open --background /Applications/Docker.app
```

**WSL2:**
```bash
curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
sudo sh /tmp/get-docker.sh
sudo usermod -aG docker $USER
```

Enable Kubernetes in Docker Desktop: Settings → Kubernetes → Enable → Apply & Restart

### 3. Install and Configure Nexus

#### Check if Nexus Already Exists

```bash
if curl -s -o /dev/null -w "%{http_code}" http://localhost:8081/ | grep -q "200"; then
    echo "Nexus already running at http://localhost:8081"
    NEXUS_RUNNING=true
else
    NEXUS_RUNNING=false
fi

# Check if Nexus container exists but stopped
if docker ps -a | grep -q nexus; then
    echo "Nexus container exists"
    docker start nexus 2>/dev/null || true
    NEXUS_RUNNING=true
fi
```

#### Install Nexus via Docker (if not running)

```bash
docker pull sonatype/nexus3:latest

docker run -d --name nexus \
  --restart unless-stopped \
  -p 8081:8081 \
  -p 8082:8082 \
  -p 8083:8083 \
  -p 8084:8084 \
  -p 8085:8085 \
  -p 8086:8086 \
  -p 8087:8087 \
  -p 8088:8088 \
  -v nexus-data:/nexus-data \
  -p 8089:8089 \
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
NEXUS_PWD=$(docker exec nexus cat /nexus-data/admin.password 2>/dev/null | head -1)
```

### 4. Configure Nexus Repositories

#### Get Nexus Admin Password

```bash
if [ -z "$NEXUS_PWD" ]; then
    NEXUS_PWD=$(docker exec nexus cat /nexus-data/admin.password 2>/dev/null | head -1)
fi
NEXUS_USER="admin"
```

#### Docker Hosted Repository (port 8082)

```bash
curl -X POST -u "${NEXUS_USER}:${NEXUS_PWD}" \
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

#### Docker Hub Proxy (port 8083)

```bash
curl -X POST -u "${NEXUS_USER}:${NEXUS_PWD}" \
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
    "proxy": {
      "remoteUrl": "https://registry-1.docker.io",
      "contentMaxAge": 1440,
      "metadataMaxAge": 1440
    }
  }'
```

#### Docker Group (port 8088)

```bash
curl -X POST -u "${NEXUS_USER}:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/docker/group" \
  -d '{
    "name": "docker-all",
    "online": true,
    "httpPort": 8088,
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
      "httpPort": 8088
    }
  }'
```

#### Maven Central Proxy (port 8084)

Maven Central proxy is created by default. Verify:

```bash
curl -u "${NEXUS_USER}:${NEXUS_PWD}" http://localhost:8081/service/rest/v1/repositories | grep maven-central
```

#### Maven Hosted Repository (port 8087)

```bash
curl -X POST -u "${NEXUS_USER}:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/maven/hosted" \
  -d '{
    "name": "maven-hosted",
    "online": true,
    "storage": {
      "blobStoreName": "default",
      "strictContentTypeValidation": true,
      "writePolicy": "ALLOW"
    }
  }'
```

#### Maven Group Repository (port 8089)

Create a group that combines maven-central and maven-hosted:

```bash
curl -X POST -u "${NEXUS_USER}:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/maven/group" \
  -d '{
    "name": "maven-public",
    "online": true,
    "storage": {
      "blobStoreName": "default",
      "strictContentTypeValidation": true
    },
    "group": {
      "memberNames": ["maven-central", "maven-hosted"]
    }
  }'
```

#### PyPI Proxy (port 8085)

```bash
curl -X POST -u "${NEXUS_USER}:${NEXUS_PWD}" \
  --header "Content-Type: application/json" \
  "http://localhost:8081/service/rest/v1/repositories/pypi/proxy" \
  -d '{
    "name": "pypi-proxy",
    "online": true,
    "remoteUrl": "https://pypi.org",
    "storage": {
      "blobStoreName": "default"
    }
  }'
```

#### Helm Charts Hosted (port 8086)

```bash
curl -X POST -u "${NEXUS_USER}:${NEXUS_PWD}" \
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

### 5. Configure Docker Insecure Registries

**macOS (Docker Desktop):**
Docker Desktop → Settings → Docker Engine → Add to config:

```json
{
  "insecure-registries": [
    "localhost:8082",
    "localhost:8083",
    "localhost:8088"
  ]
}
```

Then Apply & Restart Docker.

**WSL2:**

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

### 6. Configure Maven with Nexus Mirror

Create a Maven group repository that combines central proxy and hosted repo, then configure Maven to use it:

```bash
mkdir -p ~/.m2
cat > ~/.m2/settings.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<settings>
  <mirrors>
    <mirror>
      <id>nexus-maven-public</id>
      <mirrorOf>*</mirrorOf>
      <url>http://localhost:8089/repository/maven-public/</url>
    </mirror>
  </mirrors>
  <servers>
    <server>
      <id>nexus-maven-public</id>
      <username>admin</username>
      <password>admin123</password>
    </server>
    <server>
      <id>maven-hosted</id>
      <username>admin</username>
      <password>admin123</password>
    </server>
  </servers>
  <profiles>
    <profile>
      <id>nexus</id>
      <repositories>
        <repository>
          <id>nexus-maven-public</id>
          <url>http://localhost:8089/repository/maven-public/</url>
          <releases>
            <enabled>true</enabled>
          </releases>
          <snapshots>
            <enabled>true</enabled>
          </snapshots>
        </repository>
      </repositories>
      <pluginRepositories>
        <pluginRepository>
          <id>nexus-maven-public</id>
          <url>http://localhost:8089/repository/maven-public/</url>
        </pluginRepository>
      </pluginRepositories>
    </profile>
  </profiles>
  <activeProfiles>
    <activeProfile>nexus</activeProfile>
  </activeProfiles>
</settings>
EOF
```

This configuration makes Maven use Nexus as the default central repository by:
1. Mirroring all repositories (`<mirrorOf>*</mirrorOf>`) to Nexus maven-public group
2. Adding Nexus repositories to Maven's search path
3. Allowing both releases and snapshots from Nexus

### 7. Configure pip to Use Nexus PyPI

**macOS:**
```bash
mkdir -p ~/.pip
cat > ~/.pip/pip.conf << 'EOF'
[global]
index-url = http://localhost:8085/repository/pypi-proxy/simple
trusted-host = localhost
EOF
```

**WSL2:**
```bash
mkdir -p ~/.config/pip
cat > ~/.config/pip/pip.conf << 'EOF'
[global]
index-url = http://localhost:8085/repository/pypi-proxy/simple
trusted-host = localhost
EOF
```

Or use environment variable:
```bash
export PIP_INDEX_URL=http://localhost:8085/repository/pypi-proxy/simple
export PIP_TRUSTED_HOST=localhost
```

### 8. Configure Helm Repository

```bash
helm repo add local http://localhost:8086/repository/helm-charts/ --force
helm repo update
```

### 9. Configure Kubernetes with Docker Registry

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

### 10. Update Global AGENTS.md

After setup is complete, append Nexus configuration to the workspace AGENTS.md:

```markdown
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
```

## Repository Structure

```
Nexus Repositories:
├── Docker
│   ├── docker-hosted (port 8082)  → Local images
│   ├── docker-hub (port 8083)     → Docker Hub mirror
│   └── docker-all (port 8088)      → Group (hosted + hub)
├── Maven
│   ├── maven-central (port 8084)  → Central proxy
│   └── maven-hosted (port 8087)    → Releases
├── PyPI
│   └── pypi-proxy (port 8085)      → PyPI mirror
└── Helm
    └── helm-charts (port 8086)     → Hosted charts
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
curl -s -o /dev/null -w "%{http_code}" http://localhost:8085/repository/pypi-proxy/simple/
```

## Troubleshooting

| Issue                        | Solution                                                |
| ---------------------------- | ------------------------------------------------------- |
| Java not found               | Run `source ~/.zshrc` or restart terminal              |
| Nexus not responding         | Check container: `docker ps`                          |
| Docker Hub proxy not working | Restart Docker for insecure registry changes           |
| K8s image pull failed        | Verify `kubectl get secrets nexus-registry`           |
| Maven can't download deps    | Check `~/.m2/settings.xml` exists                     |
| pip can't download packages  | Check `~/.pip/pip.conf` or env vars                   |
| Docker registry refused      | Ensure insecure registries configured in Docker Desktop |

## Notes

- Nexus admin password: `docker exec nexus cat /nexus-data/admin.password`
- Change default password after first login
- If Nexus already installed, this skill won't change existing configuration

## Final Step: Update Global AGENTS.md

After setup is complete, run the script to update AGENTS.md:

**macOS/WSL2:**
```bash
bash local-dev-platform/scripts/update-agents-md.sh
```

You will be prompted to choose:
- **1) Workspace** - Update jim-skills/AGENTS.md
- **2) Global** - Update ~/.agents/AGENTS.md
- **3) Both** - Update both locations (default)