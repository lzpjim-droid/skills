#!/bin/bash

alias python='docker run --rm -it -v python-packages:/root/.local -v $(pwd):/workspace -w /workspace python-runner:3.13 python'
alias pip='docker run --rm -it -v python-packages:/root/.local -v $(pwd):/workspace -w /workspace python-runner:3.13 pip'
alias uv='docker run --rm -it -v python-packages:/root/.local -v $(pwd):/workspace -w /workspace python-runner:3.13 uv'
