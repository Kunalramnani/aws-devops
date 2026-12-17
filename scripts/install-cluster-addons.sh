#!/usr/bin/env bash
set -euo pipefail

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace \
  --set controller.service.type=LoadBalancer \
  --set controller.service.annotations."service\\.beta\\.kubernetes\\.io/aws-load-balancer-type"=nlb \
  --set controller.service.annotations."service\\.beta\\.kubernetes\\.io/aws-load-balancer-scheme"=internet-facing

helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  -f monitoring/values.yaml

kubectl apply -f kubernetes/servicemonitor.yaml
kubectl get svc -n ingress-nginx
