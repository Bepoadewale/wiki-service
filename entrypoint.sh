#!/bin/bash
set -euo pipefail

echo ">>> Starting Docker daemon (DinD)..."
dockerd \
    --host=unix:///var/run/docker.sock \
    --exec-opt native.cgroupdriver=cgroupfs \
    --storage-driver=overlay2 \
    &
sleep 4

echo ">>> Waiting for Docker to be ready..."
until docker info >/dev/null 2>&1; do
    echo "Docker not ready yet..."
    sleep 1
done
echo ">>> Docker is ready."


# =====================================================
#   CREATE K3D CLUSTER WITH TRAEFIK (INGRESS ENABLED)
# =====================================================
echo ">>> Creating k3d cluster (Traefik enabled)..."
k3d cluster create wiki-cluster \
    --api-port 6550 \
    --servers 1 \
    --agents 0 \
    -p "8080:80@loadbalancer"


echo ">>> Waiting for Kubernetes API..."
until kubectl get nodes >/dev/null 2>&1; do
    echo "kube not ready..."
    sleep 2
done
echo ">>> Kubernetes API ready."


# =====================================================
#   BUILD & IMPORT FASTAPI IMAGE
# =====================================================
echo ">>> Building FastAPI docker image..."
docker build -t wiki-service:latest ./wiki-service

echo ">>> Importing image into k3d..."
k3d image import wiki-service:latest -c wiki-cluster


# =====================================================
#   DEPLOY HELM CHART
# =====================================================
echo ">>> Installing Helm chart..."
kubectl create namespace wiki --dry-run=ignore -o yaml | kubectl apply -f -
helm upgrade --install wiki ./wiki-chart -n wiki


# =====================================================
#   WAIT FOR PODS
# =====================================================
echo ">>> Waiting for pods to be ready..."

kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=wiki-fastapi    -n wiki --timeout=180s
kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=wiki-grafana    -n wiki --timeout=180s
kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=wiki-postgres   -n wiki --timeout=180s
kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=wiki-prometheus -n wiki --timeout=180s

echo ">>> All pods Ready."


# =====================================================
#   INGRESS HEALTH TEST
# =====================================================
echo ">>> Testing ingress..."
if curl -sf http://localhost:8080/health >/dev/null; then
    echo ">>> Ingress routing OK"
else
    echo ">>> Ingress routing FAILED"
fi


# =====================================================
#   FINAL INFO
# =====================================================
echo ""
echo ">>> SYSTEM READY — Endpoints:"
echo "    FastAPI Users:     http://localhost:8080/users"
echo "    FastAPI Posts:     http://localhost:8080/posts"
echo "    Grafana:           http://localhost:8080/grafana"
echo "    Prometheus:        http://localhost:8080/prometheus"
echo ""
echo ">>> Container will stay alive."

tail -f /dev/null