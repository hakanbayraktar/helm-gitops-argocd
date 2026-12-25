# ⚓ Helm & GitOps (Argo CD) Hands-on Lab Serisi

Bu depo, modern Kubernetes ortamlarında paketleme standardı olan **Helm (v3)** ile sürekli dağıtım ve durum senkronizasyon standardı olan **GitOps (Argo CD)** pratiklerini uçtan uca uygulamak üzere hazırlanmış eksiksiz laboratuvar serisidir.

## Mimari ve Müfredat Akışı

```text
[ Geliştirici / DevOps ] ──> [ Helm Chart (Author Tier) ] ──> [ GitHub Deposu ]
                                                                     │
                                    ┌────────────────────────────────┘
                                    ▼
                             [ Argo CD Controller ]
                                    │
                  ┌─────────────────┴─────────────────┐
                  ▼                                   ▼
          [ Staging Ortamı ]                  [ Production Ortamı ]
          (replica: 1, debug)                 (replica: 3, ingress)
```

## Laboratuvar Listesi

| Lab Kodu | Başlık | Dizin | Odak Konusu |
|---|---|---|---|
| **LAB-HLM-01** | Helm Chart Mimarisi ve Paket Geliştirme | [`lab-01-helm-chart-authoring/`](lab-01-helm-chart-authoring/README.md) | Go Templates, `_helpers.tpl`, `values.yaml` |
| **LAB-HLM-02** | Helm Chart Doğrulama ve Paketleme | [`lab-02-helm-lint-and-packaging/`](lab-02-helm-lint-and-packaging/README.md) | `helm lint`, `helm template`, `helm package` |
| **LAB-GOP-01** | Argo CD Kurulumu ve GitOps Mimarisi | [`lab-03-argocd-installation-setup/`](lab-03-argocd-installation-setup/README.md) | Argo CD controller, Server, Web UI erişimi |
| **LAB-GOP-02** | Deklaratif Application CRD ile Dağıtım | [`lab-04-declarative-gitops-sync/`](lab-04-declarative-gitops-sync/README.md) | Staging & Prod ortamları, Automated Sync |
| **LAB-GOP-03** | GitOps Self-Healing ve Drift Yönetimi | [`lab-05-self-healing-and-drift/`](lab-05-self-healing-and-drift/README.md) | OutOfSync tespiti, otomatik düzeltme |

## Dizin Yapısı

```text
helm-gitops-argocd/
├── charts/
│   └── web-ecommerce/                # Kurumsal Helm Paketi (Author Tier)
│       ├── Chart.yaml                # Chart metadata ve sürüm bilgisi
│       ├── values.yaml               # Varsayılan konfigürasyon
│       ├── values-staging.yaml       # Staging ortamı parametreleri
│       ├── values-production.yaml    # Production ortamı parametreleri
│       └── templates/                # Kubernetes manifest şablonları
│           ├── _helpers.tpl          # Go template yardımcıları
│           ├── deployment.yaml
│           ├── service.yaml
│           ├── ingress.yaml
│           ├── configmap.yaml
│           └── NOTES.txt
├── gitops/                           # Deklaratif Argo CD Tanımları
│   ├── namespace.yaml                # Staging ve Production namespaces
│   ├── app-staging.yaml              # Staging ortamı Application CRD
│   ├── app-production.yaml           # Production ortamı Application CRD
│   └── app-of-apps.yaml              # Root Application (App-of-Apps modeli)
├── scripts/                          # Otomasyon ve Test Betikleri
│   ├── setup-argocd.sh               # Kümeye Argo CD kurma ve şifre alma
│   └── test-gitops-sync.sh           # Drift ve senkronizasyon izleme
├── lab-01-helm-chart-authoring/      # Adım adım Lab 1 rehberi
├── lab-02-helm-lint-and-packaging/   # Adım adım Lab 2 rehberi
├── lab-03-argocd-installation-setup/ # Adım adım Lab 3 rehberi
├── lab-04-declarative-gitops-sync/   # Adım adım Lab 4 rehberi
└── lab-05-self-healing-and-drift/    # Adım adım Lab 5 rehberi
```

## Hızlı Başlangıç

### 1. Chart Doğrulama
```bash
helm lint charts/web-ecommerce
helm template test charts/web-ecommerce -f charts/web-ecommerce/values-staging.yaml
```

### 2. Kümeye Argo CD Kurulumu
```bash
chmod +x scripts/setup-argocd.sh
./scripts/setup-argocd.sh
```

### 3. GitOps Uygulamalarını Yayına Alma
Production ortamı Ingress kullanır; önce LAB-GOP-02'nin 3. adımındaki Traefik'i kurun.

```bash
kubectl apply -f gitops/namespace.yaml
kubectl apply -f gitops/app-staging.yaml
kubectl apply -f gitops/app-production.yaml
```
