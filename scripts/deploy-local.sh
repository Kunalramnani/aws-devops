#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
kubectl apply -f "$ROOT/kubernetes/namespace.yaml"
kubectl apply -f "$ROOT/kubernetes/configmap.yaml"
kubectl apply -f "$ROOT/kubernetes/service.yaml"
kubectl apply -f "$ROOT/kubernetes/deployment.yaml"
kubectl apply -f "$ROOT/kubernetes/ingress.yaml"
