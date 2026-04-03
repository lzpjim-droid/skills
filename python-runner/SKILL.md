---
name: python-docker
description: Run Python, pip, and uv in Docker containers with persistent package storage. Each Python version links to a Docker image, and commands delegate to Docker from the host shell. Use when you need isolated Python environments with consistent package management.
compatibility: Requires Docker installed and running. Works on macOS, Linux, and Windows (PowerShell). Internet access needed for pulling Python images.
metadata:
  version: "1.0"
  author: jimlzp
---

# Python Docker Runner

This skill sets up Docker-based Python environments where `python`, `pip`, and `uv` commands run in Docker containers while appearing to work from the host shell.

## Prerequisites

- Docker installed and running
- Internet access for pulling Python images
- macOS, Linux, or Windows

## Workflow

### 1. Pre-Check Docker

```bash
docker --version
docker ps
```

### 2. Build Docker Image

```bash
docker-compose -f assets/docker-compose.yml build
```

### 3. Setup Shell Integration

**macOS/Linux (add to `~/.zshrc` or `~/.bashrc`):**

```bash
source /path/to/scripts/pyenv.sh
```

**Windows PowerShell (add to profile):**

```powershell
. /path/to/scripts/pyenv.ps1
```

### 4. Verify Installation

```bash
python --version    # Should show Python 3.13.x from Docker
pip --version
uv --version
```

## Architecture

### Files

```
python-docker/
├── SKILL.md                  # This file
├── scripts/
│   ├── pyenv.sh              # Shell functions (macOS/Linux)
│   └── pyenv.ps1             # Shell functions (Windows)
├── references/               # Documentation
└── assets/
    ├── docker-compose.yml    # Volume definition
    └── docker/
        └── 3.13/
            └── Dockerfile    # Python 3.13 + uv
```

### Volume

- **Name:** `python-packages`
- **Mount path:** `/root/.local` (pip default)
- **Purpose:** Persists installed packages across containers

### Command Mapping

| Host Command | Docker Command |
|--------------|----------------|
| `python` | `docker run --rm -it -v python-packages:/root/.local -v $(pwd):/workspace -w /workspace python-runner:3.13 python` |
| `pip` | Same with `pip` |
| `uv` | Same with `uv` |

### Working Directory

- Current directory is mounted as `/workspace`
- Scripts run in container but see host files

## Docker Image

**Image:** `python-runner:3.13`
- Base: `python:3.13-slim`
- Includes: Python 3.13, pip, uv

## Usage Examples

### Run Python Script

```bash
python script.py
```

### Install Packages

```bash
pip install flask requests
uv pip install numpy pandas
```

### Run Interactive Python

```bash
python -i
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Command not found | Source the pyenv script: `source pyenv.sh` |
| Docker not running | Start Docker Desktop |
| Permission denied | Check Docker has access to current directory |
| Package not found | Ensure volume was created: `docker volume ls` |

## Uninstall/Deactivate

Remove the source line from your shell config (`~/.zshrc`, `~/.bashrc`, or PowerShell profile).

## Notes

- Native Python is replaced while sourced
- All packages install to Docker volume
- Working directory syncs between host and container
