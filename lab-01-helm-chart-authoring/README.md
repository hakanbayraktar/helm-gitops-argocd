# LAB-HLM-01 — Helm Chart Mimarisi ve Paket Geliştirme (Author Tier)

| Seviye | Tahmini Süre | Profil / Araçlar | Açık Portlar |
|---|---|---|---|
| Orta Düzey | 40 Dakika | `helm`, `kubectl`, `go-template` | Yok |

## Amaç
- Statik Kubernetes YAML dosyalarını parametrik, yeniden kullanılabilir Helm şablonlarına dönüştürmek.
- Standart Helm dizin hiyerarşisini (`Chart.yaml`, `values.yaml`, `templates/`, `_helpers.tpl`) anlamak.
- Go şablon dili (Go Template syntax) mantığını (`{{ .Values }}`, `{{ .Release.Name }}`, `{{ include }}`) kavramak.
- Ortamlar arası konfigürasyon ayrımını (`values-staging.yaml`, `values-production.yaml`) kurgulamak.

## Ön Koşullar
- Helm CLI v3 veya üzeri kurulu olmalıdır (`helm version`).
- Kubernetes küme erişimi (`kubectl cluster-info`) hazır olmalıdır.

## Mimari ve Çalışma Modeli

```text
[ values.yaml / values-env.yaml ] ──┐
                                     ├──> [ Helm Engine ] ──> [ Standart Kubernetes YAML ]
[ templates/*.yaml + _helpers.tpl ] ┘
```

## Adım Adım Uygulama Rehberi

Komutlar repo kök dizininde çalıştırılır:

```bash
cd ~/helm-gitops-argocd
```

### 1. Helm Chart Dizin Ağacının İncelenmesi
Proje kök dizininde yer alan `charts/web-ecommerce` yapısını inceleyin:

```bash
ls -la charts/web-ecommerce
ls -la charts/web-ecommerce/templates
```

Standart bileşenler:
- `Chart.yaml`: Paketin adı, sürümü (`version`) ve uygulama sürümü (`appVersion`).
- `values.yaml`: Varsayılan yapılandırma parametreleri.
- `templates/_helpers.tpl`: Ortak adlandırma ve etiket (label) fonksiyonları.
- `templates/*.yaml`: Kubernetes manifest şablonları.

### 2. Chart Metadata Tanımı (`Chart.yaml`)
`charts/web-ecommerce/Chart.yaml` dosyasını görüntüleyin:

```yaml
apiVersion: v2
name: web-ecommerce
description: Kurumsal E-Ticaret Helm Paketi
type: application
version: 1.0.0
appVersion: "2.1.0"
```

### 3. Şablon Yardımcıları (`_helpers.tpl`)
Ortak etiket ve adlandırma kuralları `_helpers.tpl` içinde tanımlanır:

```bash
cat charts/web-ecommerce/templates/_helpers.tpl
```

Burada `web-ecommerce.fullname` ve `web-ecommerce.labels` fonksiyonları tüm şablonlarda tutarlı isimlendirme sağlar.

### 4. Şablonların Render Edilmesi (Local Dry-Run)
Şablonların varsayılan değerlerle nasıl bir Kubernetes çıktısı ürettiğini görmek için `helm template` çalıştırın:

```bash
helm template test-release charts/web-ecommerce
```

Farklı ortam değerleri ile test etmek için:

```bash
# Staging ortamı değerleri ile render:
helm template staging-release charts/web-ecommerce -f charts/web-ecommerce/values-staging.yaml

# Production ortamı değerleri ile render:
helm template prod-release charts/web-ecommerce -f charts/web-ecommerce/values-production.yaml
```

## Doğal Doğrulama ve Beklenen Sonuç
1. `helm template` komutunun hatasız sıfır dönüş kodu (`exit 0`) ile Kubernetes kaynaklarını konsola dökmesi.
2. `values-staging.yaml` kullanıldığında replika sayısının `1`, `values-production.yaml` kullanıldığında `3` olması.
3. Production çıktısında `Ingress` kaynağının üretildiği, staging çıktısında ise üretilmediği doğrulanmalıdır.
