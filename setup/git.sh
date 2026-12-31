#!/bin/sh
# Gives Argo CD and Kargo access to your fork of this repository.
# Needed once per cluster; every example then uses the same credentials.
# Usage: GITOPS_REPO=https://github.com/<you>/kargo-quick-temp.git ./setup/git.sh
set -eu

: "${GITOPS_REPO:?Set GITOPS_REPO to the HTTPS URL of your fork of this repository}"
GIT_USERNAME=${GIT_USERNAME:-git}

if [ -z "${GIT_TOKEN:-}" ]; then
  trap 'stty echo' EXIT INT TERM
  printf 'GitHub token (input is hidden): '
  stty -echo; read -r GIT_TOKEN; stty echo; echo
fi

secret() { # namespace, label
  kubectl --context kind-kargo-cookbook apply -f - <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: gitops-repo
  namespace: $1
  labels:
    $2
stringData:
  type: git
  url: $GITOPS_REPO
  repoURL: $GITOPS_REPO
  username: $GIT_USERNAME
  password: $GIT_TOKEN
YAML
}

secret argocd "argocd.argoproj.io/secret-type: repository"
# Kargo shares credentials in this namespace with every Project.
secret kargo-shared-resources "kargo.akuity.io/cred-type: git"
