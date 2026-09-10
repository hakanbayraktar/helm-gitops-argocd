# LAB-GOP-01 — Argo CD Kurulumu ve GitOps Mimarisi

| Seviye | Tahmini Süre | Profil / Araçlar | Açık Portlar |
|---|---|---|---|
| Orta Düzey | 40 Dakika | `kubectl`, `argocd`, `curl` | 8080 (Web UI) |

[LAB-GOP-01.zip](LAB-GOP-01.zip)

## Amaç
- GitOps prensiplerini ve Argo CD mimarisini (Git = Single Source of Truth) kavramak.
- Kubernetes kümesi içine resmi Argo CD denetleyicilerini ve web arayüzünü kurmak.
- Yönetici kimlik bilgilerini (`argocd-initial-admin-secret`) almak.
- Yerel geliştirme ortamında web arayüzüne port-forward ile bağlanmak.

## Ön Koşullar
- Çalışır durumda bir Kubernetes kümesi (`kubectl get nodes`).
- `kubectl` CLI aracı.

## Mimari ve Çalışma Modeli

```text
                                  ┌──> [ Argo CD Application Controller ] ──> (Kubernetes API)
[ Tarayıcı / Argo CLI ] ──(8080)──┤
                                  └──> [ Argo CD Server (Web UI / API) ]
                                                │
                                                ▼
                                   [ Argo CD Repo Server ] ──> (GitLab / GitHub)
```

## Adım Adım Uygulama Rehberi

### 1. Kurulum Betiğinin Çalıştırılması
`scripts/setup-argocd.sh` betiği kurulumu, namespace hazırlığını ve parola alımını otomatik yürütür:

```bash
chmod +x scripts/setup-argocd.sh
./scripts/setup-argocd.sh
```

Manuel kurulum yapmak isterseniz:

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

### 2. Pod Durumlarının Doğrulanması
Tüm Argo CD servislerinin hazır olduğunu teyit edin:

```bash
kubectl get pods -n argocd
```

### 3. Yönetici Şifresini Çözümleme
Başlangıç `admin` şifresini Secret nesnesinden okuyun:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
echo ""
```

### 4. Web Arayüzüne Bağlanma
Argo CD Server servisini yerel 8080 portuna yönlendirin:

```bash
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

Tarayıcınızda `https://localhost:8080` adresine gidin:
- **Kullanıcı:** `admin`
- **Şifre:** Yukarıdaki adımda aldığınız şifre.

## Doğal Doğrulama ve Beklenen Sonuç
1. `kubectl get pods -n argocd` komutunun `argocd-server`, `argocd-repo-server` ve `argocd-application-controller` podlarını `Running` durumunda listelemesi.
2. Web tarayıcısında Argo CD gösterge panosunun (dashboard) hatasız açılması ve giriş yapılabilmesi.
