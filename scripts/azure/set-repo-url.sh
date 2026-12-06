#!/usr/bin/env bash
# One-time: write your GitHub repository URL into the Argo CD files.
#   ./scripts/azure/set-repo-url.sh myorg/railshack-azure
set -euo pipefail
repo="${1:?usage: set-repo-url.sh <owner>/<repo>}"
grep -rl "https://github.com/YOUR-ORG/YOUR-REPO.git" gitops | xargs sed -i "s#https://github.com/YOUR-ORG/YOUR-REPO.git#https://github.com/${repo}.git#g"
echo "Argo CD will read https://github.com/${repo}.git — commit and push this change."
