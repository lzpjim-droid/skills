# Skills

Agent skills for local development environment.

## Skills

| Skill | Description |
|-------|-------------|
| [local-dev-platform](local-dev-platform/) | Local dev platform with Nexus (Maven, PyPI, Docker, Helm) |
| [local-dev-pipeline](local-dev-pipeline/) | CI/CD pipeline: build → test → release → deploy |
| [python-runner](python-runner/) | Python Docker runner |

## Quick Start

```bash
# Setup local platform
bash local-dev-platform/scripts/update-agents-md.sh

# Run pipeline
export APP_NAME=myapp
./local-dev-pipeline/scripts/pipeline.sh
```
