#!/bin/sh
# Creates a local kind cluster with Argo CD and Kargo, ready for any example.
# Safe to run again. For local testing only: the passwords are public.
set -eu

CLUSTER=kargo-cookbook
KIND_NODE=kindest/node:v1.32.2
CERT_MANAGER=v1.21.2
ARGO_CD=10.10.5
KARGO=1.12.10

for tool in docker kind kubectl helm; do
  command -v "$tool" >/dev/null || { echo "Please install $tool first." >&2; exit 1; }
done

if ! kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  kind create cluster --name "$CLUSTER" --image "$KIND_NODE" --config - <<YAML
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
  extraPortMappings:
  - {containerPort: 31080, hostPort: 31080, listenAddress: 127.0.0.1} # Argo CD
  - {containerPort: 31081, hostPort: 31081, listenAddress: 127.0.0.1} # Kargo
YAML
fi

# Always name the context, so no other cluster can be changed by accident.
install() {
  helm upgrade --install "$@" --kube-context "kind-$CLUSTER" \
    --create-namespace --wait --timeout 10m >/dev/null
}

echo "Installing cert-manager and Argo CD (a few minutes the first time)..."
install cert-manager cert-manager --namespace cert-manager \
  --repo https://charts.jetstack.io --version "$CERT_MANAGER" \
  --set crds.enabled=true &
cert_manager=$!

# Password is 'admin'
install argocd argo-cd --namespace argocd \
  --repo https://argoproj.github.io/argo-helm --version "$ARGO_CD" \
  --set 'configs.secret.argocdServerAdminPassword=$2a$10$5vm8wXaSdbuff0m9l21JdevzXBzJFPCi8sy6OOnpZMAG.fOXL7jvO' \
  --set configs.params."server\.insecure"=true \
  --set dex.enabled=false \
  --set notifications.enabled=false \
  --set server.service.type=NodePort \
  --set server.service.nodePortHttp=31080 &
argo_cd=$!

wait "$cert_manager"
wait "$argo_cd"

echo "Installing Kargo..."
# The chart is public, but an expired ghcr.io login on your machine would make
# the download fail with a 403. An unrelated dummy login makes helm ignore it.
anonymous=$(mktemp -d)
trap 'rm -r "$anonymous"' EXIT
echo '{"auths":{"example.invalid":{"auth":"YTpi"}}}' >"$anonymous/config.json"

# Password is 'admin'
DOCKER_CONFIG=$anonymous install kargo oci://ghcr.io/akuity/kargo-charts/kargo \
  --registry-config "$anonymous/config.json" \
  --namespace kargo \
  --version "$KARGO" \
  --set api.service.type=NodePort \
  --set api.service.nodePort=31081 \
  --set api.tls.enabled=false \
  --set api.adminAccount.passwordHash='$pbkdf2-sha256$600000$Fc8fnFyUR9wjfx7Mu0BuEA$IIOU/KwMqEZuFpq0uAGwJTLTgrI0Ep8g7p.XRgId3Ks' \
  --set api.adminAccount.tokenSigningKey=local-testing-only \
  --set database.postgres.password=kargo

cat <<MSG

Ready.
  Kargo:   http://localhost:31081  (password: admin)
  Argo CD: http://localhost:31080  (user: admin, password: admin)
MSG
