<div align="center">

<img src="frontend/public/brand/tki-mark.webp" width="60" alt="Taman Kopo Indah V">

# `website-tki`

Website Publik & Tur 3D Taman Kopo Indah V (Railway SSR + Caddy)

<p>
  <img alt="Astro 7.5" src="https://img.shields.io/badge/Astro-7.5-173026?style=flat-square&amp;logo=astro&amp;logoColor=white&amp;labelColor=0D1B16">
  <img alt="React 19" src="https://img.shields.io/badge/React-19.3-173026?style=flat-square&amp;logo=react&amp;logoColor=61DAFB&amp;labelColor=0D1B16">
  <img alt="TypeScript 6" src="https://img.shields.io/badge/TypeScript-6.0-274E6E?style=flat-square&amp;logo=typescript&amp;logoColor=white&amp;labelColor=0D1B16">
  <img alt="Node" src="https://img.shields.io/badge/Node-%3E%3D22.23.4-3B6E4A?style=flat-square&amp;logo=nodedotjs&amp;logoColor=white&amp;labelColor=0D1B16">
  <img alt="Railway SSR" src="https://img.shields.io/badge/Deploy-Railway%20SSR%20%2B%20Caddy-274E6E?style=flat-square&amp;labelColor=0D1B16">
  <img alt="WebGL" src="https://img.shields.io/badge/3D%20Tour-WebGL%20tki__bin__v1-8E5528?style=flat-square&amp;labelColor=0D1B16">
</p>

<p>
  <a href="#tampilan-halaman-aktual">Tampilan</a> &#183;
  <a href="#jalankan-lokal">Lokal</a> &#183;
  <a href="#deployment-aktif-railway-dinamis--opsi-vercel">Railway</a> &#183;
  <a href="#variabel-lingkungan">Env</a> &#183;
  <a href="#gimana-data--tur-3d-bekerja">Data &amp; 3D</a> &#183;
  <a href="#build-cek-dan-ssr">Build &amp; SSR</a>
</p>

</div>

Website publik Taman Kopo Indah V berbasis Astro 7, React 19, dan tur interior 3D WebGL (`tki_bin_v1`). **Di produksi saat ini berjalan dinamis di Railway** (`https://website-tki-production.up.railway.app`) memakai container tunggal `node:26-alpine` berisi **Caddy 2 (`:8080`) + Astro SSR Node (`127.0.0.1:4321`)** yang menarik katalog langsung dari `backend-tki` lewat `middleware.ts` (TTL 3 detik).

<img src="docs/screenshots/home.webp" alt="Tampilan Beranda Taman Kopo Indah V" width="100%">

## Tampilan Halaman Aktual

Diambil dari hasil build lokal `frontend/dist` (`1280px` WebP):

| Gardenville (`/cluster/gardenville/`) | Peta Kawasan (`/peta/`) |
| :---: | :---: |
| <img src="docs/screenshots/gardenville.webp" alt="Halaman Cluster Gardenville" width="100%"> | <img src="docs/screenshots/peta.webp" alt="Peta Interaktif Kawasan" width="100%"> |

| Katalog Properti (`/katalog/`) | Kontak (`/kontak/`) |
| :---: | :---: |
| <img src="docs/screenshots/katalog.webp" alt="Halaman Katalog Properti" width="100%"> | <img src="docs/screenshots/kontak.webp" alt="Halaman Kontak" width="100%"> |

> Catatan QA visual: tangkapan layar mobile `390x844` di Chrome headless menunjukkan sedikit overflow horizontal pada hero beranda (teks judul dan kotak pencarian melebar melewati tepi kanan 390px), jadi sengaja tidak dipajang dulu dan perlu dicek ulang pada stylesheet mobile.

## Jalankan Lokal

Node.js sesuai [.node-version](.node-version) (`>=22.23.4`). Jalankan dari root repo:

```powershell
npm ci
npm run dev --workspace frontend
```

Server dev nyala di `http://127.0.0.1:4321` dan mem-proxy `/api` ke `DEV_API_ORIGIN` (default `http://127.0.0.1:3000`). Jika `API_URL` kosong atau backend mati, Astro otomatis fallback ke [shared/catalog.json](shared/catalog.json).

Untuk menarik katalog asli dari backend Rust lokal saat dev/build:

```powershell
$env:API_URL = 'http://127.0.0.1:3000'
npm run dev --workspace frontend
```

```diff
# Jebakan umum: source.ts sudah menambahkan /api/v1/export/catalog sendiri
- API_URL=http://127.0.0.1:3000/api
+ API_URL=http://127.0.0.1:3000
```

## Deployment Aktif (Railway Dinamis) & Opsi Vercel

Container produksi ([Dockerfile](Dockerfile), [start.sh](start.sh), [Caddyfile](Caddyfile)):

```mermaid
flowchart LR
    U["Pengunjung"] --> C["Caddy 2 (:8080)"]
    C -->|"/_astro, /images, /heroes, /brand, /media"| S["/app/frontend/dist/client"]
    C -->|"/api/*"| B["backend-tki (Railway)"]
    C -->|"HTML SSR + routes"| N["Astro Node Entry (127.0.0.1:4321)"]
    N -->|"GET /api/v1/export/catalog (TTL 3s)"| B
```

- [start.sh](start.sh) menyalakan `node /app/frontend/dist/server/entry.mjs` di `127.0.0.1:4321` lalu Caddy di `:8080`. Jika salah satu proses berhenti, container langsung keluar agar Railway melakukan restart otomatis.
- [Caddyfile](Caddyfile) menangani kompresi `gzip`/`zstd`, cache `immutable` untuk `/_astro/*` dan aset ber-query `?v=`, 6 redirect klaster lama (`302` ke `/hunian/` & `/komersial/`), serta proxy `/api/*` ke `API_PROXY_TARGET` (`https://backend-tki-production.up.railway.app`).
- Perubahan konten katalog/artikel/fasilitas/redirect dari dashboard tampil otomatis lewat `middleware.ts` (TTL 3 detik) tanpa rebuild. Data tur 3D tetap di-snapshot saat build, sehingga cukup redeploy bila pose/grid 3D berubah.
- **Opsi statis (Vercel):** tersedia di [vercel.json](vercel.json) (root, output `frontend/dist`, HSTS `max-age=31536000`). Perhatikan bahwa [Caddyfile](Caddyfile) dan [frontend/vercel.json](frontend/vercel.json) saat ini masih memakai `Strict-Transport-Security: max-age=63072000; includeSubDomains; preload`.

## Variabel Lingkungan

| Variabel | Dipakai oleh | Default |
| :--- | :--- | :--- |
| `API_URL` | [frontend/src/data/source.ts](frontend/src/data/source.ts) & [frontend/tour-data.mjs](frontend/tour-data.mjs) saat build/SSR (fallback: `PUBLIC_API_URL`, lalu [shared/catalog.json](shared/catalog.json)) | Railway (`Dockerfile`) / lokal fallback |
| `API_PROXY_TARGET` | [Caddyfile](Caddyfile) `reverse_proxy /api/*` | `https://backend-tki-production.up.railway.app` |
| `DEV_API_ORIGIN` | Proxy HTTP `/api` pada [frontend/astro.config.mjs](frontend/astro.config.mjs) | `http://127.0.0.1:3000` |
| `SITE_URL` | Canonical URL & `sitemap.xml.ts` | `https://website-tki-production.up.railway.app` (Railway) / `https://tamankopoindah.co.id` (Astro) |
| `ASTRO_OUTPUT` | `server` (Railway Dockerfile) atau `static` | `static` (lokal) |
| `PORT` | Port HTTP Caddy container | `8080` |

## Gimana Data & Tur 3D Bekerja

- **Loader katalog ([frontend/src/data/source.ts](frontend/src/data/source.ts)):** fetch `GET {API_URL}/api/v1/export/catalog` (timeout 3 dtk), validasi bentuk JSON minimal, lalu fallback aman ke [shared/catalog.json](shared/catalog.json).
- **Middleware SSR ([frontend/src/middleware.ts](frontend/src/middleware.ts)):** refresh katalog di RAM dengan TTL 3 detik (single-flight, stale-while-revalidate), eksekusi redirect dinamis dari API (hanya relative path atau `http`/`https`), dan set `Cache-Control`.
- **Sinkronisasi browser ([frontend/src/scripts/live-sync.ts](frontend/src/scripts/live-sync.ts)):** memperbarui kontak kantor & marketing langsung di sisi klien.
- **Formulir kontak ([frontend/src/components/ContactForm.tsx](frontend/src/components/ContactForm.tsx)):** validasi WhatsApp 8-22 karakter, kirim ke `POST /api/inquiries`, lalu tetap menyediakan draf WhatsApp dan `mailto:` jika API tidak terjangkau atau kena limit `5/menit/IP`.
- **Tur 3D ([frontend/tour-data.mjs](frontend/tour-data.mjs)):** hanya meminta slug lantai yang dikenal di [frontend/src/data/walkable.json](frontend/src/data/walkable.json) lewat `GET /api/v1/models3d/{slug}`. Grid dari API wajib lolos validasi dimensi, `cells_per_metre === 40`, batas dinding, `format === 'tki_bin_v1'`, dan rentang pose kamera.

## Peta Rute ([frontend/src/pages/](frontend/src/pages/))

Semua halaman memakai `trailingSlash: 'always'` dan `inlineStylesheets: 'always'`:

- Utama: `index.astro` (`/`), `hunian/index.astro`, `komersial/index.astro`, `katalog/index.astro`, `cluster/[slug].astro`
- Informasi: `peta.astro`, `brosur.astro`, `faq/index.astro`, `kontak/index.astro`, `pengelolaan/{index,[slug]}.astro`
- Arsip: `berita/{index,[slug],hal/[page],kategori/[slug]}.astro`, `galeri/{index,hal/[page]}.astro`
- Utilitas: `sitemap.xml.ts`, `404.astro`

## Build, Cek, dan SSR

```powershell
# Build statis lokal + cek halaman & tur 3D
$env:ASTRO_OUTPUT = 'static'
npm run check --workspace frontend
npm run build --workspace frontend
node scripts/check-site.mjs
node scripts/check-tour.mjs

# Build mode SSR Node (sama seperti Railway)
$env:ASTRO_OUTPUT = 'server'
$env:API_URL = 'http://127.0.0.1:3000'
npm run build --workspace frontend
$env:HOST = '127.0.0.1'
$env:PORT = '4321'
node frontend/dist/server/entry.mjs
```

Pengolahan ulang media mentah (memerlukan susunan folder sesuai `scripts/photos.json`; FFmpeg untuk video):

```powershell
node scripts/prepare-photos.mjs D:\Asset_web
node scripts/prepare-videos.mjs D:\Asset_web
```

---

<div align="center">
  <sub>TAMAN KOPO INDAH V &#183; <code>website-tki</code></sub><br>
  <a href="https://github.com/greenlifehouse325-ai/tamankopoindah5">Monorepo</a> &#183;
  <strong>website-tki</strong> &#183;
  <a href="https://github.com/arieffajar2552-code/dashboard-tki">dashboard-tki</a> &#183;
  <a href="https://github.com/arieffajar2552-code/backend-tki">backend-tki</a>
</div>
