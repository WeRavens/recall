# Recall AI Proxy (Cloudflare Workers)

Proxy gratis di Cloudflare Workers (kuota gratis hingga 100.000 request/hari) dengan **Multi-Provider Fallback otomatis**:

`Groq` -> `OpenRouter (:free)` -> `Cloudflare Workers AI` -> `Gemini` -> `NVIDIA NIM`

Jika salah satu provider terkena limit (`429`) atau error sementara, Worker otomatis meneruskan ke provider berikutnya secara transparan.

---

## Cara 1: Deploy Langsung lewat Dashboard Cloudflare (Tanpa Install CLI)

1. Buka [dash.cloudflare.com](https://dash.cloudflare.com) -> **Workers & Pages** -> pilih Worker kamu (`recall-ai-proxy`).
2. Klik **Edit code**, ganti seluruh isinya dengan kode dari `src/index.js`, lalu klik **Deploy**.
3. Buka tab **Settings** -> **Variables and Secrets** -> tambahkan **Secret** untuk API Key yang kamu miliki (cukup isi yang ingin dipakai):
   - `GROQ_API_KEY` = `gsk_...`
   - `GEMINI_API_KEY` = `AIza...`
   - `NVIDIA_API_KEY` = `nvapi-...`
   - `OPENROUTER_API_KEY` = `sk-or-...`
4. *(Opsional, Tanpa API Key)* Untuk mengaktifkan **Cloudflare Workers AI** sebagai cadangan terakhir:
   - Masih di Worker tersebut, buka **Settings** -> **Bindings** -> **Add** -> pilih **Workers AI**.
   - Isi **Variable name** dengan `AI` -> klik **Save** / **Deploy**.
   - Cloudflare Workers AI otomatis aktif tanpa perlu API key (kuota gratis 10.000 Neurons/hari).

---

## Cara 2: Deploy lewat Terminal (Wrangler CLI)

```bash
cd cloud/recall-ai-proxy
npx wrangler login
npx wrangler secret put GROQ_API_KEY
npx wrangler secret put GEMINI_API_KEY
npx wrangler secret put NVIDIA_API_KEY
npx wrangler secret put OPENROUTER_API_KEY
npx wrangler deploy
```

---

## Menghubungkan ke Aplikasi Flutter Recall

```bash
# Development
flutter run --dart-define=RECALL_AI_ENDPOINT=https://recall-ai-proxy.dev-weravens.workers.dev

# Build Release APK (dengan obfuscation)
flutter build apk --release --obfuscate --split-debug-info=build/debug-info --dart-define=RECALL_AI_ENDPOINT=https://recall-ai-proxy.dev-weravens.workers.dev
```

---

## Verifikasi Login Firebase (Production)

Di Cloudflare Dashboard -> Worker -> **Settings** -> **Variables and Secrets**:
- `FIREBASE_PROJECT_ID` = ID proyek Firebase kamu
- `REQUIRE_FIREBASE_AUTH` = `true`

---

## Cara Mengetes Semua Provider Gratis (Groq, Gemini, NVIDIA, OpenRouter, Cloudflare AI)

1. Untuk mengetes per provider dari terminal/PowerShell, sementara ubah `REQUIRE_FIREBASE_AUTH` ke `"false"` (lalu kembalikan ke `"true"` setelah selesai tes).
2. Kirim request dengan header `X-Force-Provider` (`groq`, `gemini`, `nvidia`, `openrouter`, atau `cloudflare-ai`):

```powershell
foreach ($p in @("groq", "gemini", "nvidia", "openrouter", "cloudflare-ai")) {
  $body = '{"model":"openai/gpt-oss-20b","messages":[{"role":"user","content":"Balas OK"}],"max_tokens":32}'
  $res = Invoke-WebRequest -Uri "https://recall-ai-proxy.dev-weravens.workers.dev" -Method Post -ContentType "application/json" -Headers @{ "X-Force-Provider" = $p } -Body $body -UseBasicParsing
  Write-Output "$p => HTTP $($res.StatusCode) | X-Recall-Provider: $($res.Headers['X-Recall-Provider'])"
}
```

3. Setelah semua `HTTP 200`, kembalikan `REQUIRE_FIREBASE_AUTH` ke `"true"` lalu tes langsung di aplikasi Recall (login -> **Smart Generator** -> **AI Generate**).
