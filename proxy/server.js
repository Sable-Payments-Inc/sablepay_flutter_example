const express = require('express');
const dotenv = require('dotenv');

dotenv.config();

const app = express();
const port = Number(process.env.PORT || 8787);
const webOrigin = process.env.WEB_ORIGIN || '*';
const apiKey = process.env.SABLEPAY_API_KEY;
const merchantId = process.env.SABLEPAY_MERCHANT_ID;
const targetBaseUrl = (process.env.SABLEPAY_TARGET_BASE_URL || 'https://sandbox-api.sablepay.io/api/v1/').replace(/\/?$/, '/');

if (!apiKey || !merchantId) {
  console.error('[proxy] Missing SABLEPAY_API_KEY or SABLEPAY_MERCHANT_ID in proxy .env');
  process.exit(1);
}

app.use(express.json());

app.use((req, res, next) => {
  res.header('Access-Control-Allow-Origin', webOrigin);
  res.header('Vary', 'Origin');
  res.header('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.header('Access-Control-Allow-Headers', 'Content-Type,Accept,Authorization,X-API-Key,X-Merchant-ID,User-Agent');
  if (req.method === 'OPTIONS') {
    res.status(204).end();
    return;
  }
  next();
});

async function forward(req, res, path, method) {
  try {
    const url = new URL(path, targetBaseUrl).toString();
    const upstream = await fetch(url, {
      method,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-API-Key': apiKey,
        'X-Merchant-ID': merchantId,
        'User-Agent': 'SablePay-Flutter-Proxy/1.0.0'
      },
      body: method === 'POST' ? JSON.stringify(req.body || {}) : undefined
    });

    const text = await upstream.text();

    const requestId = upstream.headers.get('x-request-id');
    const retryAfter = upstream.headers.get('retry-after');
    if (requestId) {
      res.setHeader('x-request-id', requestId);
    }
    if (retryAfter) {
      res.setHeader('retry-after', retryAfter);
    }

    res.status(upstream.status);
    res.type('application/json');
    res.send(text);
  } catch (error) {
    res.status(502).json({
      error: 'Proxy request failed',
      details: String(error)
    });
  }
}

app.post('/api/v1/payments/create', async (req, res) => {
  await forward(req, res, 'payments/create', 'POST');
});

app.get('/api/v1/payments/:paymentId', async (req, res) => {
  const paymentId = encodeURIComponent(req.params.paymentId);
  await forward(req, res, `payments/${paymentId}`, 'GET');
});

app.get('/api/v1/payments', async (req, res) => {
  const query = new URLSearchParams(req.query).toString();
  await forward(req, res, `payments${query ? `?${query}` : ''}`, 'GET');
});

app.get('/health', (_req, res) => {
  res.json({ ok: true });
});

app.listen(port, () => {
  console.log(`[proxy] Listening on http://localhost:${port}`);
  console.log(`[proxy] Forwarding to ${targetBaseUrl}`);
  console.log(`[proxy] Allowed web origin: ${webOrigin}`);
});
