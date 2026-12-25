# LAB-HLM-02 — Helm Chart Doğrulama, Paketleme ve Sürüm Yönetimi

| Seviye | Tahmini Süre | Profil / Araçlar | Açık Portlar |
|---|---|---|---|
| Orta Düzey | 35 Dakika | `helm`, `tar` | Yok |

## Amaç
- Helm şablonlarının sentaks ve mantıksal kurallarını `helm lint` aracıyla statik analize tabi tutmak.
- Kubernetes API doğrulamasını `--dry-run=server` ile gerçekleştirmek.
- Paketi sıkıştırılmış arşiv formatında (`.tgz`) paketlemek (`helm package`).
- Semantik sürümleme (`Semantic Versioning - SemVer`) kurallarını chart geliştirme sürecine entegre etmek.

## Ön Koşullar
- Helm v3 CLI kurulu olmalıdır.
- `charts/web-ecommerce` dizini eksiksiz bulunmalıdır.

## Mimari ve Çalışma Modeli

```text
[ Kaynak Dizin ] ──> [ helm lint ] ──> [ helm package ] ──> [ web-ecommerce-1.0.0.tgz ]
                           │                                            │
                     (Hata & Uyarılar)                          (Dağıtıma Hazır Arşiv)
```

## Adım Adım Uygulama Rehberi

Komutlar repo kök dizininde çalıştırılır:

```bash
cd ~/helm-gitops-argocd
```

### 1. Statik Kod Analizi ve Kuralların Doğrulanması
Geliştirilen paketin kurallara uygunluğunu kontrol edin:

```bash
helm lint charts/web-ecommerce
```

Tüm değer dosyalarını lint testine dahil edin:

```bash
helm lint charts/web-ecommerce -f charts/web-ecommerce/values-staging.yaml
helm lint charts/web-ecommerce -f charts/web-ecommerce/values-production.yaml
```

Çıktıda `1 chart(s) linted, 0 chart(s) failed` ifadesi görülmelidir.

### 2. Canlı Küme Üzerinde Dry-Run Simülasyonu
Küme bağlantınız aktifken manifestoların API şemasına uygunluğunu simüle edin:

```bash
helm install dryrun-test charts/web-ecommerce --dry-run=server --namespace default
```

Bu işlem kümeye hiçbir kaynak yazmadan Kubernetes API sunucusuna doğrulama isteği gönderir.

### 3. Chart Paketleme (`helm package`)
Paketin dağıtıma hazır `.tgz` arşivini oluşturun:

```bash
mkdir -p dist
helm package charts/web-ecommerce --destination dist/
```

Oluşturulan paketi inceleyin:

```bash
ls -lh dist/
tar -ztvf dist/web-ecommerce-1.0.0.tgz
```

## Doğal Doğrulama ve Beklenen Sonuç
1. `helm lint` komutunun `0 chart(s) failed` ile başarıyla sonuçlanması.
2. `dist/` dizini altında `web-ecommerce-1.0.0.tgz` dosyasının oluşması.
3. `tar -ztvf` komutunun paket içerisindeki `Chart.yaml`, `values.yaml` ve şablon dosyalarını eksiksiz listelemesi.

## Temizlik

Paket dizinini silin:

```bash
rm -rf dist
```
