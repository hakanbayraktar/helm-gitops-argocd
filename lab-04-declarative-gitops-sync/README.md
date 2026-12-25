# LAB-GOP-02 — Deklaratif Application CRD ile Çoklu Ortam Dağıtımı

| Seviye | Tahmini Süre | Profil / Araçlar | Açık Portlar |
|---|---|---|---|
| İleri Düzey | 45 Dakika | `kubectl`, `helm`, Traefik chart `42.4.0` | 18082 (Argo CD arayüzü) |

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

### 3. Ingress Controller Kurulumu

Production ortamında bir `Ingress` vardır. Ingress Controller yoksa adresi boş kalır ve Argo CD uygulamayı `Progressing` gösterir.

```bash
helm repo add traefik https://traefik.github.io/charts
```

```bash
helm repo update traefik
```

```bash
helm upgrade --install traefik traefik/traefik --version 42.4.0 --namespace traefik --create-namespace --set service.spec.type=ClusterIP --set providers.kubernetesIngress.publishedService.enabled=false --set providers.kubernetesIngress.ingressEndpoint.ip=127.0.0.1 --set providers.kubernetesCRD.enabled=false --skip-crds --wait
```

Çıktının sonunda `traefik ... has been deployed successfully` görünür.

### 4. Production Application Tanımının Uygulanması
Production ortamı için hazırlanmış manifestoyu devreye alın:

```bash
kubectl apply -f gitops/app-production.yaml
```

`finalizer` ile ilgili `Warning` satırı beklenen bir uyarıdır.

### 5. Senkronizasyon Durumunun İzlenmesi
Argo CD Git deposunu çekip kaynakları oluşturur. İki uygulamanın da hazır olmasını bekleyin:

```bash
kubectl wait --for=jsonpath='{.status.sync.status}'=Synced application/web-ecommerce-staging application/web-ecommerce-production -n argocd --timeout=300s
```

```bash
kubectl wait --for=jsonpath='{.status.health.status}'=Healthy application/web-ecommerce-staging application/web-ecommerce-production -n argocd --timeout=300s
```

```bash
kubectl get applications.argoproj.io -n argocd
```

İki satırda da `Synced` ve `Healthy` görünür.

Staging kaynaklarını listeleyin; 1 Pod `Running` olur:

```bash
kubectl get pods,svc -n staging
```

Production kaynaklarını listeleyin; 3 Pod `Running` olur, Ingress'in `ADDRESS` sütunu `127.0.0.1` gösterir:

```bash
kubectl get pods,svc,ingress -n production
```

Ingress üzerinden bir istek gönderin; çıktı `200` olur:

```bash
kubectl run curl-test -n production --attach --rm --restart=Never --quiet --image=curlimages/curl:8.24.0 --command -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: ecommerce.local' http://traefik.traefik.svc
```

### 6. Arayüzde Görme

LAB-GOP-01'in 4. adımıyla arayüzü açın ve girin. **Applications** sayfasında iki kartta da `Healthy` ve `Synced` yazar. `web-ecommerce-staging` kartına (1) tıklayın.

![Applications listesi](images/01-applications.png)

Kaynak ağacı açılır. Üstte uygulamanın durumu (1), ağaçta Argo CD'nin kurduğu Deployment (2) görünür.

![Staging kaynak ağacı](images/02-staging-agac.png)

## Temizlik

LAB-GOP-03 aynı uygulamaları kullanır; devam edecekseniz silmeyin. Silmek için Application'ları ve namespace'leri kaldırın:

```bash
kubectl delete -f gitops/app-staging.yaml -f gitops/app-production.yaml
```

```bash
kubectl delete -f gitops/namespace.yaml
```

Traefik'i kaldırın:

```bash
helm uninstall traefik -n traefik
```

```bash
kubectl delete namespace traefik
```

```bash
helm repo remove traefik
```

Argo CD'yi kaldırmak için LAB-GOP-01'in Temizlik bölümünü uygulayın.
