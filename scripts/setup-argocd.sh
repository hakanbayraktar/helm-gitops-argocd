#!/usr/bin/env bash
set -euo pipefail

echo "================================================================="
echo "Argo CD GitOps Kurulum Betiği"
echo "================================================================="

# 1. Kubectl kontrolü
if ! command -v kubectl &> /dev/null; then
    echo "HATA: 'kubectl' komutu bulunamadı. Lütfen Kubernetes CLI aracını kurun."
    exit 1
fi

echo "[1/4] Kubernetes küme erişimi test ediliyor..."
kubectl cluster-info > /dev/null

# 2. Namespace kontrolü ve oluşturma
echo "[2/4] 'argocd' namespace'i hazırlanıyor..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

# 3. Argo CD resmi manifestlerinin uygulanması
echo "[3/4] Argo CD resmi manifestoları uygulanıyor..."
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo "Argo CD servislerinin ayağa kalkması bekleniyor (yaklaşık 1-2 dakika)..."
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd
kubectl wait --for=condition=available --timeout=300s deployment/argocd-repo-server -n argocd

# 4. Parola ve Erişim Bilgilerinin Alınması
echo "[4/4] Kurulum tamamlandı! Yönetici erişim bilgileri alınıyor..."
echo "-----------------------------------------------------------------"

ADMIN_PASS=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d || echo "Parola sırrı bulunamadı veya henüz oluşturuluyor.")

echo "Kullanıcı Adı : admin"
echo "Başlangıç Şifresi : ${ADMIN_PASS}"
echo "-----------------------------------------------------------------"
echo "Argo CD Web UI Port-Forward Komutu:"
echo "  kubectl port-forward svc/argocd-server -n argocd 8080:443"
echo ""
echo "Tarayıcınızdan erişin: https://localhost:8080"
echo "================================================================="
