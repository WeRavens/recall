const GROQ_CHAT_URL = "https://api.groq.com/openai/v1/chat/completions";
const NVIDIA_CHAT_URL = "https://integrate.api.nvidia.com/v1/chat/completions";
const OPENROUTER_CHAT_URL = "https://openrouter.ai/api/v1/chat/completions";

const GOOGLE_JWKS_URL =
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

const ALLOWED_GROQ_MODELS = new Set([
  "openai/gpt-oss-20b",
  "openai/gpt-oss-120b",
  "qwen/qwen3.8-27b",
  "meta-llama/llama-4-scout-17b-16e-instruct",
  "qwen/qwen3-32b",
  "llama-3.3-70b-versatile",
  "llama-3.1-8b-instant",
]);

function corsHeaders() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization, X-Force-Provider",
    "Access-Control-Expose-Headers": "X-Recall-Provider",
  };
}

function jsonResponse(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      ...corsHeaders(),
      ...extraHeaders,
    },
  });
}

function base64UrlToUint8Array(base64Url) {
  const base64 = base64Url.replace(/-/g, "+").replace(/_/g, "/");
  const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

function decodeBase64UrlJson(segment) {
  const bytes = base64UrlToUint8Array(segment);
  return JSON.parse(new TextDecoder().decode(bytes));
}

async function verifyFirebaseIdToken(token, projectId) {
  const parts = token.split(".");
  if (parts.length !== 3) return false;

  const [headerB64, payloadB64, signatureB64] = parts;
  const header = decodeBase64UrlJson(headerB64);
  const payload = decodeBase64UrlJson(payloadB64);

  if (header.alg !== "RS256" || !header.kid) return false;

  const nowSec = Math.floor(Date.now() / 1000);
  if (!payload.exp || payload.exp < nowSec) return false;
  if (!payload.iat || payload.iat > nowSec + 300) return false;
  if (payload.aud !== projectId) return false;
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) {
    return false;
  }
  if (!payload.sub || typeof payload.sub !== "string") return false;

  const jwksRes = await fetch(GOOGLE_JWKS_URL, {
    cf: { cacheTtl: 3600, cacheEverything: true },
  });
  if (!jwksRes.ok) return false;
  const jwks = await jwksRes.json();
  const jwk = (jwks.keys || []).find((k) => k.kid === header.kid);
  if (!jwk) return false;

  const cryptoKey = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"],
  );

  const signedData = new TextEncoder().encode(`${headerB64}.${payloadB64}`);
  const signature = base64UrlToUint8Array(signatureB64);
  return crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    signature,
    signedData,
  );
}

async function callOpenAiCompatible({
  url,
  apiKey,
  model,
  messages,
  temperature,
  maxTokens,
  extraHeaders = {},
}) {
  const payload = {
    model,
    messages,
    ...(typeof temperature === "number" ? { temperature } : {}),
    ...(typeof maxTokens === "number"
      ? { max_tokens: Math.min(maxTokens, 4096) }
      : {}),
  };

  const res = await fetch(url, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`,
      ...extraHeaders,
    },
    body: JSON.stringify(payload),
    signal: AbortSignal.timeout(12000),
  });

  const text = await res.text();
  return { ok: res.ok, status: res.status, text };
}

async function callGeminiNative({ apiKey, messages, temperature, maxTokens }) {
  const systemParts = [];
  const contents = [];
  for (const m of messages) {
    const role = (m?.role || "user").toString();
    const text = (m?.content || "").toString();
    if (!text) continue;
    if (role === "system") {
      systemParts.push({ text });
    } else {
      contents.push({
        role: role === "assistant" ? "model" : "user",
        parts: [{ text }],
      });
    }
  }
  if (contents.length === 0) {
    contents.push({ role: "user", parts: [{ text: "OK" }] });
  }

  const body = {
    ...(systemParts.length > 0
      ? { systemInstruction: { parts: systemParts } }
      : {}),
    contents,
    generationConfig: {
      ...(typeof temperature === "number" ? { temperature } : {}),
      ...(typeof maxTokens === "number"
        ? { maxOutputTokens: Math.min(maxTokens, 4096) }
        : {}),
    },
  };

  const models = ["gemini-3.8-flash", "gemini-2.5-flash"];
  let lastStatus = 500;
  let lastText = "";
  for (const model of models) {
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;
    const res = await fetch(url, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": apiKey,
      },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(12000),
    });
    const text = await res.text();
    if (res.ok) {
      const parsed = JSON.parse(text);
      const reply =
        parsed?.candidates?.[0]?.content?.parts
          ?.map((p) => p?.text || "")
          .join("")
          .trim() || "";
      if (reply) {
        return {
          ok: true,
          status: 200,
          text: JSON.stringify({
            id: `gemini-${Date.now()}`,
            object: "chat.completion",
            model,
            choices: [
              {
                index: 0,
                message: { role: "assistant", content: reply },
                finish_reason: "stop",
              },
            ],
          }),
        };
      }
    }
    lastStatus = res.status;
    lastText = text;
    if (res.status !== 404) break;
  }
  return { ok: false, status: lastStatus, text: lastText };
}

async function callNvidiaWithFallback({ apiKey, messages, temperature, maxTokens }) {
  const candidates = [
    "google/gemma-4-31b-it",
    "google/gemma-3-12b-it",
    "meta/llama-3.2-90b-vision-instruct",
  ];

  let lastRes = { ok: false, status: 404, text: "" };
  for (const model of candidates) {
    const res = await callOpenAiCompatible({
      url: NVIDIA_CHAT_URL,
      apiKey,
      model,
      messages,
      temperature,
      maxTokens,
    });
    if (res.ok) return res;
    lastRes = res;
    if (res.status !== 404) return res;
  }

  try {
    const modelsRes = await fetch("https://integrate.api.nvidia.com/v1/models", {
      headers: { Authorization: `Bearer ${apiKey}` },
      signal: AbortSignal.timeout(8000),
    });
    if (modelsRes.ok) {
      const modelsData = await modelsRes.json();
      const dynamicIds = (modelsData?.data || [])
        .map((m) => m?.id)
        .filter(
          (id) =>
            typeof id === "string" &&
            (id.includes("instruct") || id.includes("-it")) &&
            !id.includes("embed") &&
            !id.includes("rerank") &&
            !id.includes("guard"),
        )
        .slice(0, 1);
      for (const model of dynamicIds) {
        const res = await callOpenAiCompatible({
          url: NVIDIA_CHAT_URL,
          apiKey,
          model,
          messages,
          temperature,
          maxTokens,
        });
        if (res.ok) return res;
        lastRes = res;
      }
    }
  } catch {
    // Ignore discovery errors
  }
  return lastRes;
}

async function callCloudflareWorkersAi(env, { messages, temperature, maxTokens }) {
  if (!env.AI || typeof env.AI.run !== "function") {
    return {
      ok: false,
      status: 503,
      text: JSON.stringify({ error: "Workers AI binding 'AI' tidak ditemukan." }),
    };
  }
  const cfModels = [
    "@cf/meta/llama-4-scout-17b-16e-instruct",
    "@cf/meta/llama-3.3-70b-instruct-fp8-fast",
    "@cf/google/gemma-3-12b-it",
    "@cf/meta/llama-3.2-3b-instruct",
    "@cf/qwen/qwen3-30b-a3b-fp8",
  ];
  let lastError = "Workers AI empty response";
  for (const model of cfModels) {
    try {
      const result = await env.AI.run(model, {
        messages,
        ...(typeof temperature === "number" ? { temperature } : {}),
        ...(typeof maxTokens === "number"
          ? { max_tokens: Math.min(maxTokens, 2048) }
          : {}),
      });
      const content = (
        result?.response ??
        result?.choices?.[0]?.message?.content ??
        ""
      )
        .toString()
        .trim();
      if (content) {
        return {
          ok: true,
          status: 200,
          text: JSON.stringify({
            id: `cf-ai-${Date.now()}`,
            object: "chat.completion",
            model,
            choices: [
              {
                index: 0,
                message: { role: "assistant", content },
                finish_reason: "stop",
              },
            ],
          }),
        };
      }
    } catch (e) {
      lastError = `${model}: ${e?.message || e}`;
    }
  }
  return {
    ok: false,
    status: 502,
    text: JSON.stringify({ error: `Workers AI error: ${lastError}` }),
  };
}

async function handleFeedback(request, env) {
  const botToken = (env.TELEGRAM_BOT_TOKEN || "").trim();
  const chatId = (env.TELEGRAM_CHAT_ID || "").trim();
  if (!botToken || !chatId) {
    return jsonResponse(
      { error: "Telegram feedback bot is not configured on this worker." },
      503,
    );
  }

  let body;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: "Invalid JSON body" }, 400);
  }

  const category = (body?.category || "other").toString().trim().slice(0, 32);
  const message = (body?.message || "").toString().trim();
  const contactEmail = (body?.contactEmail || "").toString().trim().slice(0, 120);
  const userId = (body?.userId || "guest").toString().trim().slice(0, 80);
  const languageCode = (body?.languageCode || "id").toString().trim().slice(0, 12);
  const platform = (body?.platform || "unknown").toString().trim().slice(0, 24);
  const appVersion = (body?.appVersion || "1.0.0").toString().trim().slice(0, 24);
  const imageBase64 = typeof body?.imageBase64 === "string" ? body.imageBase64 : "";
  const imageFileName = (body?.imageFileName || "screenshot.jpg")
    .toString()
    .trim()
    .slice(0, 64);

  if (message.length < 10 || message.length > 2000) {
    return jsonResponse(
      { error: "Feedback message must be between 10 and 2000 characters." },
      400,
    );
  }

  const headerLines = [
    `📩 Recall Feedback [${category.toUpperCase()}]`,
    `App: v${appVersion} (${platform}, lang=${languageCode})`,
    `User: ${userId}`,
    ...(contactEmail ? [`Reply: ${contactEmail}`] : []),
    "",
    message,
  ].join("\n");

  try {
    if (imageBase64 && imageBase64.length <= 5_000_000) {
      const binary = atob(imageBase64);
      const bytes = new Uint8Array(binary.length);
      for (let i = 0; i < binary.length; i++) {
        bytes[i] = binary.charCodeAt(i);
      }
      const form = new FormData();
      form.append("chat_id", chatId);
      form.append(
        "photo",
        new Blob([bytes], { type: "image/jpeg" }),
        imageFileName,
      );
      form.append("caption", headerLines.slice(0, 1024));

      const tgRes = await fetch(
        `https://api.telegram.org/bot${botToken}/sendPhoto`,
        {
          method: "POST",
          body: form,
          signal: AbortSignal.timeout(15000),
        },
      );
      if (!tgRes.ok) {
        const errText = await tgRes.text();
        return jsonResponse(
          { error: `Telegram sendPhoto failed: ${errText}` },
          502,
        );
      }
      if (headerLines.length > 1024) {
        await fetch(`https://api.telegram.org/bot${botToken}/sendMessage`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            chat_id: chatId,
            text: `...(lanjutan)\n${headerLines.slice(1024)}`,
          }),
          signal: AbortSignal.timeout(10000),
        });
      }
      return jsonResponse({ ok: true });
    }

    const tgRes = await fetch(
      `https://api.telegram.org/bot${botToken}/sendMessage`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          chat_id: chatId,
          text: headerLines.slice(0, 4096),
        }),
        signal: AbortSignal.timeout(12000),
      },
    );
    if (!tgRes.ok) {
      const errText = await tgRes.text();
      return jsonResponse(
        { error: `Telegram sendMessage failed: ${errText}` },
        502,
      );
    }
    return jsonResponse({ ok: true });
  } catch (e) {
    return jsonResponse(
      { error: `Telegram relay error: ${e?.message || e}` },
      502,
    );
  }
}

function htmlResponse(html, status = 200) {
  return new Response(html, {
    status,
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Cache-Control": "public, max-age=3600",
    },
  });
}

function renderPrivacyPolicyHtml() {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Privacy Policy — Recall: Smart Flashcards</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; line-height: 1.65; color: #132A1E; background: #F7FAF8; margin: 0; padding: 24px 16px; }
    main { max-width: 780px; margin: 0 auto; background: #FFFFFF; border-radius: 16px; padding: 32px 28px; box-shadow: 0 4px 20px rgba(0,0,0,0.06); }
    h1 { margin-top: 0; color: #0B3B24; font-size: 1.8rem; }
    h2 { color: #115E38; margin-top: 1.6rem; font-size: 1.2rem; }
    .meta { color: #527564; font-size: 0.92rem; margin-bottom: 1.5rem; }
    ul { padding-left: 20px; }
    a { color: #16A34A; }
  </style>
</head>
<body>
  <main>
    <h1>Privacy Policy — Recall: Smart Flashcards</h1>
    <p class="meta">Developer: <strong>WeRavens</strong> &bull; Package: <code>com.recall.app.recall</code> &bull; Effective Date: November 17, 2026</p>

    <p>WeRavens ("we", "our", or "us") built <strong>Recall: Smart Flashcards</strong> ("Recall" or "the App") as a flashcard and spaced-repetition learning application. This Privacy Policy explains how we collect, use, store, and protect your information when you use Recall.</p>

    <h2>1. Information We Collect and Process</h2>
    <ul>
      <li><strong>Local Study Data:</strong> Decks, flashcards, images/occlusions you attach, tags, study progress, and review schedules are stored locally on your device using an on-device SQLite database and preferences storage.</li>
      <li><strong>Account Information (Optional):</strong> If you choose to sign in using Email/Password or Google Sign-In via Firebase Authentication, we process your User ID (UID), email address, and display name.</li>
      <li><strong>Cloud Sync &amp; Pro Status:</strong> For signed-in users, your Recall Pro entitlement, daily AI quota usage, and Weekly League state are stored in Google Cloud Firestore. If you use Cloud Sync (Recall Pro), your decks and flashcards are synced in compressed form to your Firestore account.</li>
      <li><strong>AI Features:</strong> When you actively use AI Smart Generator, AI Answer Evaluation, AI Mnemonics, or Weekly League AI Exams, the text/notes or answers you submit are transmitted securely over HTTPS to our AI proxy service solely to generate your requested educational output.</li>
      <li><strong>In-App Purchases:</strong> Purchases for Recall Pro (<code>recall_pro_monthly</code>, <code>recall_pro_yearly</code>) are processed securely by Google Play Billing. We do not collect or store your credit card or payment details.</li>
      <li><strong>Advertising:</strong> Recall displays optional rewarded ads via Google AdMob so free users can earn bonus AI quota. AdMob may collect device identifiers and diagnostic data in accordance with Google's Privacy Policy.</li>
      <li><strong>Support &amp; Feedback:</strong> When you submit feedback via "Contact Us / Feedback", we collect the category, message, optional reply email, app version, platform, and any screenshot you voluntarily attach in order to investigate and respond to your request.</li>
    </ul>

    <h2>2. How We Use Information</h2>
    <p>We use the collected information strictly to provide core app functionality, authenticate accounts, synchronize study data across your devices, process AI study requests, verify in-app purchases, deliver optional rewarded ads, and respond to bug reports or support requests.</p>

    <h2>3. Third-Party Services</h2>
    <p>Recall relies on trusted third-party infrastructure providers that process data under their own privacy policies:</p>
    <ul>
      <li>Google Firebase (Authentication &amp; Cloud Firestore)</li>
      <li>Google Play Billing</li>
      <li>Google AdMob</li>
      <li>Cloudflare Workers &amp; AI Inference Providers (for user-triggered AI features and support relay)</li>
    </ul>

    <h2>4. Data Retention &amp; Account Deletion</h2>
    <p>You can delete all local decks and cards at any time from <strong>Settings &rarr; Delete all decks &amp; cards</strong>, or permanently delete your account and cloud profile data from <strong>Settings &rarr; Delete account permanently</strong>. You may also request account deletion via email at <a href="mailto:dev.weravens@gmail.com">dev.weravens@gmail.com</a>. Full step-by-step deletion and retention details are available on our <a href="/delete-account">Account Deletion page</a>.</p>

    <h2>5. Children's Privacy</h2>
    <p>Recall is a general-audience educational tool and is not directed to children under 13 without parental consent. If you believe a child has provided personal data without consent, please contact us so we can remove it.</p>

    <h2>6. Contact Us</h2>
    <p>If you have any questions about this Privacy Policy or your data, please contact <strong>WeRavens</strong> at <a href="mailto:dev.weravens@gmail.com">dev.weravens@gmail.com</a>.</p>
  </main>
</body>
</html>`;
}

function renderDeleteAccountHtml() {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Account &amp; Data Deletion — Recall: Smart Flashcards</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; line-height: 1.65; color: #132A1E; background: #F7FAF8; margin: 0; padding: 24px 16px; }
    main { max-width: 780px; margin: 0 auto; background: #FFFFFF; border-radius: 16px; padding: 32px 28px; box-shadow: 0 4px 20px rgba(0,0,0,0.06); }
    h1 { margin-top: 0; color: #0B3B24; font-size: 1.75rem; }
    h2 { color: #115E38; margin-top: 1.6rem; font-size: 1.15rem; }
    .meta { color: #527564; font-size: 0.92rem; margin-bottom: 1.5rem; }
    .box { background: #F0FDF4; border: 1px solid #BBF7D0; border-radius: 12px; padding: 14px 18px; margin: 14px 0; }
    ul, ol { padding-left: 20px; }
    a { color: #16A34A; font-weight: 600; }
  </style>
</head>
<body>
  <main>
    <h1>Account &amp; Data Deletion — Recall: Smart Flashcards</h1>
    <p class="meta">Developer: <strong>WeRavens</strong> &bull; App: <strong>Recall: Smart Flashcards</strong> (<code>com.recall.app.recall</code>) &bull; Updated: November 17, 2026</p>

    <p>This page explains how users of <strong>Recall: Smart Flashcards</strong> by <strong>WeRavens</strong> can permanently delete their account and associated personal data.</p>

    <h2>1. Steps to Delete Your Account</h2>
    <div class="box">
      <strong>Option A — Delete Instantly Inside the App:</strong>
      <ol>
        <li>Open <strong>Recall: Smart Flashcards</strong> on your device and make sure you are signed in.</li>
        <li>Go to the <strong>Profile</strong> tab and tap the <strong>Settings</strong> (gear) icon in the top-right corner.</li>
        <li>Scroll to <strong>Data &amp; Backup</strong> and tap <strong>Delete account permanently</strong>.</li>
        <li>Confirm the deletion prompt. Your account and cloud profile data are deleted immediately.</li>
      </ol>
    </div>

    <div class="box">
      <strong>Option B — Request Deletion via Email (If You Uninstalled the App):</strong>
      <ol>
        <li>Send an email to <a href="mailto:dev.weravens@gmail.com?subject=Account%20Deletion%20Request%20-%20Recall">dev.weravens@gmail.com</a> with the subject: <code>Account Deletion Request — Recall: Smart Flashcards</code>.</li>
        <li>Include the <strong>registered email address</strong> of your Recall account so WeRavens can verify ownership.</li>
        <li>Your deletion request will be processed and confirmed within <strong>7 business days</strong>.</li>
      </ol>
    </div>

    <h2>2. Data Deleted Immediately Upon Account Deletion</h2>
    <ul>
      <li><strong>Authentication Account:</strong> Your Firebase Authentication record (UID, email address, display name, and sign-in tokens).</li>
      <li><strong>Cloud Profile &amp; Sync Data:</strong> Your Firestore user document (<code>users/{uid}</code>), Pro entitlement metadata, AI quota usage records, and any synced decks, flashcards, tags, and review history stored under your account.</li>
      <li><strong>Local Study Data:</strong> When deleted from inside the app, all local decks, flashcards, attached images, and review logs on your device are also erased.</li>
    </ul>

    <h2>3. Data Retained &amp; Retention Period</h2>
    <ul>
      <li><strong>Google Play Purchase Records:</strong> WeRavens does not store credit card or payment details. Billing receipts and statutory tax/purchase records remain managed by Google Play under Google's retention policies.</li>
      <li><strong>Support &amp; Feedback Emails:</strong> If you previously submitted a bug report or support email, correspondence may be retained for up to <strong>90 days</strong> after resolution for support audit purposes, then permanently deleted.</li>
      <li><strong>Server Security &amp; Abuse Logs:</strong> Transient edge/authentication logs on Cloudflare and Firebase are automatically purged within <strong>30 days</strong>.</li>
    </ul>

    <h2>4. Contact Developer</h2>
    <p>For questions about account deletion or privacy, contact <strong>WeRavens</strong> at <a href="mailto:dev.weravens@gmail.com">dev.weravens@gmail.com</a> or review our <a href="/privacy">Privacy Policy</a>.</p>
  </main>
</body>
</html>`;
}

export default {
  async fetch(request, env) {
    const reqUrl = new URL(request.url);
    if (request.method === "GET" && (reqUrl.pathname === "/privacy" || reqUrl.pathname === "/privacy/")) {
      return htmlResponse(renderPrivacyPolicyHtml());
    }
    if (request.method === "GET" && (reqUrl.pathname === "/delete-account" || reqUrl.pathname === "/delete-account/")) {
      return htmlResponse(renderDeleteAccountHtml());
    }

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders() });
    }

    if (request.method !== "POST") {
      return jsonResponse({ error: "Method Not Allowed" }, 405);
    }

    if (reqUrl.pathname === "/feedback") {
      return handleFeedback(request, env);
    }

    const requireAuth = env.REQUIRE_FIREBASE_AUTH === "true";
    if (requireAuth) {
      const projectId = (env.FIREBASE_PROJECT_ID || "").trim();
      const authHeader = request.headers.get("Authorization") || "";
      const token = authHeader.startsWith("Bearer ")
        ? authHeader.slice(7).trim()
        : "";
      if (!projectId || !token) {
        return jsonResponse({ error: "Unauthorized" }, 401);
      }
      const valid = await verifyFirebaseIdToken(token, projectId).catch(
        () => false,
      );
      if (!valid) {
        return jsonResponse({ error: "Invalid Firebase ID Token" }, 401);
      }
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return jsonResponse({ error: "Invalid JSON body" }, 400);
    }

    if (!Array.isArray(body?.messages) || body.messages.length === 0) {
      return jsonResponse({ error: "messages harus berupa array non-kosong" }, 400);
    }

    const reqArgs = {
      messages: body.messages,
      temperature: body.temperature,
      maxTokens: body.max_tokens,
    };

    const groqModel = ALLOWED_GROQ_MODELS.has(body?.model)
      ? body.model
      : "openai/gpt-oss-20b";

    // Urutan fallback otomatis (semua jalur/model gratis):
    // Groq -> OpenRouter (:free) -> Cloudflare Workers AI -> Gemini -> NVIDIA NIM
    const attempts = [];
    if (env.GROQ_API_KEY) {
      attempts.push({
        name: "groq",
        run: () =>
          callOpenAiCompatible({
            url: GROQ_CHAT_URL,
            apiKey: env.GROQ_API_KEY,
            model: groqModel,
            ...reqArgs,
          }),
      });
    }
    if (env.OPENROUTER_API_KEY) {
      attempts.push({
        name: "openrouter",
        run: () =>
          callOpenAiCompatible({
            url: OPENROUTER_CHAT_URL,
            apiKey: env.OPENROUTER_API_KEY,
            model: "openrouter/free",
            ...reqArgs,
            extraHeaders: {
              "X-Title": "Recall Flashcards",
            },
          }),
      });
    }
    if (env.AI) {
      attempts.push({
        name: "cloudflare-ai",
        run: () => callCloudflareWorkersAi(env, reqArgs),
      });
    }
    if (env.GEMINI_API_KEY) {
      attempts.push({
        name: "gemini",
        run: () =>
          callGeminiNative({
            apiKey: env.GEMINI_API_KEY,
            ...reqArgs,
          }),
      });
    }
    if (env.NVIDIA_API_KEY) {
      attempts.push({
        name: "nvidia",
        run: () =>
          callNvidiaWithFallback({
            apiKey: env.NVIDIA_API_KEY,
            ...reqArgs,
          }),
      });
    }

    const forceProvider = (request.headers.get("X-Force-Provider") || "")
      .trim()
      .toLowerCase();
    const activeAttempts = forceProvider
      ? attempts.filter((p) => p.name === forceProvider)
      : attempts;

    if (activeAttempts.length === 0) {
      return jsonResponse(
        {
          error: forceProvider
            ? `Provider '${forceProvider}' tidak tersedia atau belum dikonfigurasi.`
            : "Belum ada provider AI yang dikonfigurasi di server.",
        },
        500,
      );
    }

    let lastFailure = { status: 502, text: JSON.stringify({ error: "All AI providers failed" }) };
    for (const provider of activeAttempts) {
      try {
        const res = await provider.run();
        if (res.ok) {
          return new Response(res.text, {
            status: 200,
            headers: {
              "Content-Type": "application/json; charset=utf-8",
              "X-Recall-Provider": provider.name,
              ...corsHeaders(),
            },
          });
        }
        lastFailure = res;
      } catch (e) {
        lastFailure = {
          status: 502,
          text: JSON.stringify({ error: `${provider.name}: ${e?.message || e}` }),
        };
      }
    }

    return new Response(
      lastFailure.text || JSON.stringify({ error: "Upstream AI error" }),
      {
        status: lastFailure.status || 502,
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          ...corsHeaders(),
        },
      },
    );
  },
};
