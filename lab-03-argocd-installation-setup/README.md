# LAB-GOP-01 — Argo CD Kurulumu ve GitOps Mimarisi

| Profil / Araçlar | Açık Portlar |
|---|---|
| `kubectl`, Argo CD `v3.6.2` | 18082 (Argo CD arayüzü) |

## Amaç

- Argo CD'yi cluster'a kurmak.
- İlk `admin` parolasını Secret'tan okumak.
- Web arayüzüne `18082` portundan girmek.

## Ön Koşullar

- Çalışan bir Kubernetes cluster'ı ve ona bağlı `kubectl` (`kubectl get nodes` çıktısında node'lar `Ready`).
- `18082` portu boş olmalıdır. IP ile açmak için firewall'da da açık olmalıdır.

## Mimari ve Çalışma Modeli

GitOps'ta istenen durum Git'te durur. Argo CD cluster'ın içinde çalışır, Git'i okur ve cluster'ı oradaki duruma getirir. CI sunucusuna cluster yetkisi vermek gerekmez.

```mermaid
flowchart LR
    U["Tarayıcı"] -->|"18082"| S["argocd-server<br/>arayüz ve API"]
    R["argocd-repo-server"] -->|"manifest'leri okur"| G["Git reposu"]
    C["argocd-application-controller"] -->|"istenen durumu sorar"| R
    C -->|"karşılaştırır, uygular"| K["Kubernetes API"]
    S --> K
```

## Adım Adım Uygulama Rehberi

### 1. Argo CD'yi Kurma

```bash
cd ~/helm-gitops-argocd/lab-03-argocd-installation-setup
```

Kurulum manifesti `argocd` namespace'ini bekler; adı değiştirmeyin:

```bash
kubectl create namespace argocd
```

`applicationsets` CRD'si normal `kubectl apply` için fazla büyüktür; bu yüzden `--server-side` kullanılır:

```bash
kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.2/manifests/install.yaml
```

### 2. Pod'ların Hazır Olmasını Bekleme

```bash
kubectl wait --for=condition=Available deployment --all -n argocd --timeout=300s
```

```bash
kubectl rollout status statefulset/argocd-application-controller -n argocd --timeout=300s
```

```bash
kubectl get pods -n argocd
```

Bütün Pod'lar `1/1` ve `Running` görünür. `argocd-server`, `argocd-repo-server` ve `argocd-application-controller-0` çizimdeki üç parçadır.

### 3. Admin Parolasını Okuma

```bash
kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath='{.data.password}' | base64 -d; echo
```

Çıkan satır ilk `admin` parolasıdır.

### 4. Arayüze Girme

İkinci bir terminal açın ve servisi sunucunun `18082` portuna yönlendirin. Komut çalıştığı sürece terminal açık kalır:

```bash
kubectl port-forward svc/argocd-server -n argocd 18082:443 --address 0.0.0.0
```

İlk terminalde arayüzün adresini yazdırın. IP ile:

```bash
echo "https://$(curl -s ifconfig.me):18082"
```

Sunucunuzda Nginx ve `argocd` alan adı hazırsa:

```bash
echo "https://$(hostname -s)-argocd.devopsatolyesi.com"
```

Argo CD kendinden imzalı sertifika kullanır; IP adresinde çıkan tarayıcı uyarısını geçin. Kullanıcı adına `admin`, parolaya 3. adımdaki değeri yazın (1), **SIGN IN** düğmesine basın (2).

![Argo CD giriş ekranı](images/01-argocd-login.png)

Girişten sonra **Applications** sayfası boş açılır; ilk uygulamayı LAB-GOP-02'de tanımlayacaksınız.

![Boş Applications sayfası](images/02-bos-applications.png)

<details>
<summary><strong>İsteğe bağlı: Kurulumu tek betikle yapmak</strong></summary>

Betik 1–3. adımları birlikte yapar ve parolayı ekrana yazar:

```bash
cat ../scripts/setup-argocd.sh
```

```bash
../scripts/setup-argocd.sh
```

</details>

## Temizlik

Argo CD, LAB-GOP-02 ve LAB-GOP-03'te kullanılır; bu lablara devam edecekseniz kaldırmayın.

<details>
<summary><strong>Argo CD'yi tamamen kaldırmak</strong></summary>

`port-forward` çalışan terminalde `Ctrl+C` ile yönlendirmeyi durdurun.

Önce Application'ları silin; kurdukları kaynakları Argo CD kendisi temizler:

```bash
kubectl delete applications.argoproj.io --all -n argocd
```

```bash
kubectl delete -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.2/manifests/install.yaml
```

```bash
kubectl delete namespace argocd
```

</details>
