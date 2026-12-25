# LAB-GOP-03 — GitOps Self-Healing ve Konfigürasyon Sapması (Drift) Yönetimi

| Seviye | Tahmini Süre | Profil / Araçlar | Açık Portlar |
|---|---|---|---|
| İleri Düzey | 35 Dakika | `kubectl`, `git` | 18082 (Argo CD arayüzü) |

## Amaç
- GitOps felsefesindeki "Git tek gerçeklik kaynağıdır" (Single Source of Truth) ilkesini doğrulamak.
- Küme üzerinde yetkisiz veya doğrudan elle yapılan değişiklikleri (`kubectl edit`, `kubectl scale`, `kubectl delete`) simüle etmek.
- Argo CD'nin sapmayı (drift / OutOfSync) nasıl tespit ettiğini ve `selfHeal: true` mekanizması ile küme durumunu Git deposuyla nasıl eşitlediğini gözlemlemek.

## Ön Koşullar
- LAB-GOP-02 tamamlanmış ve `web-ecommerce-staging` uygulaması senkronize durumda olmalıdır.
- `selfHeal: true` politikasının aktif olduğu teyit edilmelidir.

## Mimari ve Çalışma Modeli

```text
[ Git Deposu ] (replicaCount: 1)
       │
       │ (Eşitlik Kontrolü)
       ▼
[ Argo CD ] <───────────────> [ Canlı Küme (Canary/Staging) ]
       │                                     │
       │ (Sapma Tespit Edildi: 1 != 5)       │ (Elle: kubectl scale --replicas=5)
       ▼                                     ▼
[ Düzeltme / Self-Healing ] ──(Zorla 1 Yap)──┘
```

## Adım Adım Uygulama Rehberi

Komutlar repo kök dizininde çalıştırılır:

```bash
cd ~/helm-gitops-argocd
```

### 1. Mevcut Durumun Tespiti
Staging ortamındaki pod sayısını kontrol edin:

```bash
kubectl get deployment web-ecommerce-staging -n staging
```

```bash
kubectl get pods -n staging
```

Pod sayısının `1` olduğu görülmelidir.

### 2. Canlı Kümeye Müdahale (Drift Oluşturma)
Küme üzerinde yetkisiz bir operasyon simüle ederek replika sayısını doğrudan `5` yapın:

```bash
kubectl scale deployment web-ecommerce-staging -n staging --replicas=5
```

Podların durumunu anlık olarak izleyin:

```bash
kubectl get deployment web-ecommerce-staging -n staging -w
```

### 3. Self-Healing Davranışının Gözlemlenmesi
`READY` sütunu kısa süre `1/5` olur, birkaç saniye içinde `1/1` değerine döner. Argo CD, Git'teki `replicaCount: 1` ile cluster'ın uyuşmadığını (`OutOfSync`) görür ve `selfHeal: true` olduğu için eski sayıyı geri yazar. Komut çok hızlı çalıştırıldıysa `1/5` satırını kaçırabilirsiniz. İzlemeyi `Ctrl+C` ile durdurun.

Argo CD'nin yaptığı işi olaylardan okuyun:

```bash
kubectl get events -n argocd --field-selector involvedObject.name=web-ecommerce-staging
```

`Synced -> OutOfSync`, `Initiated automated sync` ve `OutOfSync -> Synced` satırları görünür.

Aynı kayıtlar arayüzde de vardır. LAB-GOP-01'in 4. adımıyla arayüzü açın, `web-ecommerce-staging` uygulamasına girin ve **DETAILS** düğmesine (1) basın.

![DETAILS düğmesi](images/01-details.png)

**EVENTS** sekmesine (2) tıklayın. Listede sapma (3), otomatik sync'in başlaması (4) ve yeniden eşitlenme (5) alttan üste doğru sıralanır.

![Self-heal olayları](images/02-events.png)

### 4. Git Üzerinden Yasal Güncelleme Yapma (GitOps Akışı)
Kalıcı değişiklik Git'ten yapılır. `hakanbayraktar` reposuna yazma yetkiniz olmadığı için önce repoyu GitHub'da kendi hesabınıza fork edin, fork'unuzu clone'layın, `gitops/app-staging.yaml` içindeki `repoURL` değerini fork adresinizle değiştirip dosyayı `kubectl apply -f gitops/app-staging.yaml` ile uygulayın. Sonra fork'unuzda:

1. `charts/web-ecommerce/values-staging.yaml` dosyasını açın.
2. `replicaCount: 1` değerini `replicaCount: 2` olarak güncelleyin.
3. Git ile repoya commit atıp pushlayın:
   ```bash
   git commit -am "chore(staging): replika sayisi 2 olarak guncellendi"
   git push origin main
   ```
4. Argo CD'nin Git commit'ini algılayıp kümede pod sayısını kalıcı olarak 2'ye yükselttiğini gözlemleyin.

## Doğal Doğrulama ve Beklenen Sonuç
1. `kubectl scale --replicas=5` yapıldıktan kısa bir süre sonra Deployment'ın kendiliğinden `1` replikaya düştüğünün görülmesi.
2. Argo CD olaylarında otomatik geri döndürme (`reconciliation`) kaydının oluşması.

## Temizlik

Application'ları ve namespace'leri kaldırın:

```bash
kubectl delete -f gitops/app-staging.yaml -f gitops/app-production.yaml
```

```bash
kubectl delete -f gitops/namespace.yaml
```

LAB-GOP-02'de kurduğunuz Traefik'i kaldırın:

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
