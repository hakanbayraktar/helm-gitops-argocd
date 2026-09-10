#!/usr/bin/env bash
set -euo pipefail

echo "================================================================="
echo "GitOps Senkronizasyon ve Sapma (Drift) Testi"
echo "================================================================="

echo "[1/3] Argo CD Application Durumları:"
kubectl get applications.argoproj.io -n argocd || echo "Henüz bir Argo CD Application tanımlanmadı."

echo ""
echo "[2/3] Staging ve Production Namespace Kaynakları:"
echo "--- STAGING ---"
kubectl get deployment,pods,svc,ingress -n staging 2>/dev/null || echo "Staging ortamında henüz kaynak yok."

echo ""
echo "--- PRODUCTION ---"
kubectl get deployment,pods,svc,ingress -n production 2>/dev/null || echo "Production ortamında henüz kaynak yok."

echo ""
echo "[3/3] Drift ve Self-Healing Testi Bilgilendirmesi:"
echo "Eğer 'web-ecommerce-staging' uygulaması Self-Healing açık olarak çalışıyorsa,"
echo "aşağıdaki komutla manuel replika değişikliği yapıp geri dönüşü izleyebilirsiniz:"
echo ""
echo "  kubectl scale deployment web-ecommerce-staging -n staging --replicas=5"
echo "  kubectl get deployment web-ecommerce-staging -n staging -w"
echo ""
echo "Argo CD otomatik olarak Git reposundaki 'replicaCount: 1' durumuna geri döndürecektir."
echo "================================================================="
