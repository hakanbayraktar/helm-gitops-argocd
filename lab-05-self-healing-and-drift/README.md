# LAB-GOP-03 — GitOps Self-Healing ve Konfigürasyon Sapması (Drift) Yönetimi

| Seviye | Tahmini Süre | Profil / Araçlar | Açık Portlar |
|---|---|---|---|
| İleri Düzey | 35 Dakika | `kubectl`, `git`, `argocd` | Yok |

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
Komut çıktısında şunlar gerçekleşecektir:
1. Deployment önce kısa süreliğine `5` replikaya çıkar.
2. Argo CD döngüsü kümedeki durum ile Git deposundaki `replicaCount: 1` durumunun uyuşmadığını (`OutOfSync`) saptar.
3. `selfHeal: true` kuralı gereğince Argo CD hemen Kubernetes API'sine müdahale ederek replikayı tekrar `1` değerine çeker.
4. Fazlalık olan 4 pod `Terminating` durumuna geçer ve silinir.

### 4. Git Üzerinden Yasal Güncelleme Yapma (GitOps Akışı)
Durumu gerçekten 2 replikaya çıkarmak istiyorsanız yapılması gereken doğru işlem:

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
2. Argo CD loglarında veya etkinliklerinde otomatik geri döndürme (`reconciliation`) kaydının oluşması.

## Temizlik

Application'ları ve namespace'leri kaldırın:

```bash
kubectl delete -f gitops/app-staging.yaml -f gitops/app-production.yaml
```

```bash
kubectl delete -f gitops/namespace.yaml
```

Argo CD'yi kaldırmak için LAB-GOP-01'in Temizlik bölümünü uygulayın.
