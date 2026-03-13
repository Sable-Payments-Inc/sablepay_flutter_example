# SablePay Flutter Example App

This app mirrors the React Native SDK example flow:
- Coffee Shop POS payment creation
- Payment status lookup and polling

For Flutter Web, this example uses a local proxy to avoid CORS errors and keep
your real API key on the server side.

## Setup

1. Copy `.env.example` to `.env`.
2. Keep `SABLEPAY_BASE_URL=http://localhost:8787/api/v1/` for Web runs.
3. Start the proxy server in a new terminal:

```bash
cd proxy
cp .env.example .env
# Put your real SablePay API key and Merchant ID in proxy/.env
npm install
npm start
```

4. Start the Flutter app:

```bash
flutter pub get
flutter run -d chrome --web-port 54410
```

Keep `WEB_ORIGIN=http://localhost:54410` in `proxy/.env` or update it to match
your chosen `--web-port`.

Desktop/mobile runs can call the sandbox API directly by changing
`SABLEPAY_BASE_URL` in `.env` to `https://sandbox-api.sablepay.io/api/v1/`.
