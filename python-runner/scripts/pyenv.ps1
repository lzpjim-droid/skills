Set-Alias python "docker run --rm -it -v python-packages:/root/.local -v ${PWD}:/workspace -w /workspace python-runner:3.13 python"
Set-Alias pip "docker run --rm -it -v python-packages:/root/.local -v ${PWD}:/workspace -w /workspace python-runner:3.13 pip"
Set-Alias uv "docker run --rm -it -v python-packages:/root/.local -v ${PWD}:/workspace -w /workspace python-runner:3.13 uv"
