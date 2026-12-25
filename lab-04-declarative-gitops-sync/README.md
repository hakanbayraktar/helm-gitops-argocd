# LAB-GOP-02 — Deklaratif Application CRD ile Çoklu Ortam Dağıtımı

| Seviye | Tahmini Süre | Profil / Araçlar | Açık Portlar |
|---|---|---|---|
| İleri Düzey | 45 Dakika | `kubectl`, `argocd`, `helm` | Yok |

## Amaç
- Web UI üzerinden manuel işlem yapmak yerine, GitOps kaynaklarını deklaratif Kubernetes CRD (`Application`) olarak yönetmek.
- Tek bir Helm Chart deposundan parametre dosyaları (`values-staging.yaml`, `values-production.yaml`) ile iki farklı ortama (Staging ve Production) otomatik dağıtım sağlamak.
- Otomatik senkronizasyon (`automated sync`, `selfHeal`, `prune`) ilkelerini devreye almak.

## Ön Koşullar
- LAB-GOP-01 (Argo CD kurulumu) tamamlanmış olmalıdır.
- GitHub reposu (`helm-gitops-argocd`) erişilebilir olmalıdır.

## Mimari ve Çalışma Modeli

```text
[ GitHub Deposu ]
  ├── charts/web-ecommerce/
  └── gitops/
        ├── app-staging.yaml    ──> [ Argo CD ] ──> [ staging namespace ] (1 Replika)
        └── app-production.yaml ──> [ Argo CD ] ──> [ production namespace ] (3 Replika + Ingress)
```

## Adım Adım Uygulama Rehberi

Komutlar repo kök dizininde çalıştırılır:

```bash
cd ~/helm-gitops-argocd
```

### 1. Hedef Ortamların (Namespaces) Hazırlanması
Hedef namespace manifestosunu uygulayın:

```bash
kubectl apply -f gitops/namespace.yaml
```

### 2. Staging Application Tanımının İncelenmesi ve Uygulanması
`gitops/app-staging.yaml` manifestosunu inceleyin:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: web-ecommerce-staging
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/hakanbayraktar/helm-gitops-argocd.git
    targetRevision: main
    path: charts/web-ecommerce
    helm:
      valueFiles:
        - values.yaml
        - values-staging.yaml
  destination:
    server: https://kubernetes.default.svc
    namespace: staging
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

Uygulamayı devreye alın:

```bash
kubectl apply -f gitops/app-staging.yaml
```

### 3. Production Application Tanımının Uygulanması
Production ortamı için hazırlanmış manifestoyu devreye alın:

```bash
kubectl apply -f gitops/app-production.yaml
```

### 4. Senkronizasyon Durumunun İzlenmesi
Argo CD'nin Git deposunu çekip (fetch) kümede kaynakları oluşturduğunu izleyin:

```bash
kubectl get applications.argoproj.io -n argocd
```

Namespace bazında oluşan Pod ve Servisleri listeleyin:

```bash
kubectl get pods,svc -n staging
kubectl get pods,svc,ingress -n production
```

## Doğal Doğrulama ve Beklenen Sonuç
1. `kubectl get applications.argoproj.io -n argocd` komutunda her iki uygulamanın `SYNC STATUS: Synced` ve `HEALTH STATUS: Healthy` olduğunu görmek.
2. `staging` namespace'inde 1 podun `Running` olması.
3. `production` namespace'inde 3 podun `Running` olması ve `ingress` tanımının bulunması.

## Temizlik

LAB-GOP-03 aynı uygulamaları kullanır; devam edecekseniz silmeyin. Silmek için Application'ları ve namespace'leri kaldırın:

```bash
kubectl delete -f gitops/app-staging.yaml -f gitops/app-production.yaml
```

```bash
kubectl delete -f gitops/namespace.yaml
```

Argo CD'yi kaldırmak için LAB-GOP-01'in Temizlik bölümünü uygulayın.
