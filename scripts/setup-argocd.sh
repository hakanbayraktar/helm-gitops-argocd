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

echo "[1/4] Kubernetes cluster erişimi test ediliyor..."
kubectl cluster-info > /dev/null

# 2. Namespace kontrolü ve oluşturma
echo "[2/4] 'argocd' namespace'i hazırlanıyor..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

# 3. Argo CD resmi manifestlerinin uygulanması
echo "[3/4] Argo CD resmi manifestoları uygulanıyor..."
kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.2/manifests/install.yaml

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
echo "Arayüzü açmak için ikinci bir terminalde çalıştırın:"
echo "  kubectl port-forward svc/argocd-server -n argocd 18082:443 --address 0.0.0.0"
echo ""
echo "Adres: https://<sunucu-IP>:18082"
echo "================================================================="
