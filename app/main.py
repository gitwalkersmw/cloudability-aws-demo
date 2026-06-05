import os
from flask import Flask, jsonify

app = Flask(__name__)

APP_NAME = os.environ.get("APP_NAME", "gcp-demo")
REGION = os.environ.get("REGION", "unknown")


@app.route("/")
def index():
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>{APP_NAME}</title>
  <style>
    * {{ box-sizing: border-box; margin: 0; padding: 0; }}
    body {{
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #f0f4f8;
      display: flex;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
    }}
    .card {{
      background: white;
      border-radius: 12px;
      padding: 48px 64px;
      box-shadow: 0 4px 24px rgba(0,0,0,0.08);
      text-align: center;
      max-width: 480px;
      width: 100%;
    }}
    .logo {{ font-size: 48px; margin-bottom: 16px; }}
    h1 {{ font-size: 28px; color: #1a202c; margin-bottom: 8px; }}
    .subtitle {{ color: #718096; font-size: 15px; margin-bottom: 32px; }}
    .badge {{
      display: inline-block;
      background: #ebf8ff;
      color: #2b6cb0;
      border-radius: 9999px;
      padding: 4px 14px;
      font-size: 13px;
      font-weight: 500;
      margin: 4px;
    }}
    .badge.green {{ background: #f0fff4; color: #276749; }}
    .meta {{ margin-top: 32px; font-size: 13px; color: #a0aec0; }}
  </style>
</head>
<body>
  <div class="card">
    <div class="logo">☁️</div>
    <h1>{APP_NAME}</h1>
    <p class="subtitle">Running on Google Cloud — managed by HCP Terraform</p>
    <span class="badge green">● Healthy</span>
    <span class="badge">Region: {REGION}</span>
    <div class="meta">Cloud Run · Terraform · HCP</div>
  </div>
</body>
</html>"""


@app.route("/healthz")
def health():
    return jsonify(status="ok", app=APP_NAME, region=REGION)


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    app.run(host="0.0.0.0", port=port)
