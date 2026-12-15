---
name: reverse-proxy
description: Configure reverse proxies - Caddy, Nginx, Traefik - HTTPS certificates, subdomains, WebSockets, headers, load balancing, Cloudflare. Use when exposing self-hosted apps on a domain.
license: MIT
---
# Reverse proxy (Caddy / Nginx)

## Caddy (simplest, automatic HTTPS)
```
notes.example.com {
    reverse_proxy 127.0.0.1:3000
}
api.example.com {
    reverse_proxy 127.0.0.1:8000
    encode zstd gzip
}
```
WebSockets work automatically. `caddy reload` after edits.

## Nginx essentials
```
server {
  listen 443 ssl http2; server_name app.example.com;
  ssl_certificate ...; ssl_certificate_key ...;      # certbot manages these
  client_max_body_size 50m;
  location / {
    proxy_pass http://127.0.0.1:3000;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_http_version 1.1;                          # WebSockets:
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_read_timeout 3600s;
  }
}
```
SSE/streaming: `proxy_buffering off;`. Redirect port 80 -> 443.

## Rules
- Apps listen on `127.0.0.1` (or the Docker network), only the proxy is public.
- Make apps trust forwarded headers only from the proxy.
- Security headers at the proxy: HSTS, `X-Content-Type-Options`, `Referrer-Policy`, CSP when possible.
- Behind Cloudflare: real client IP from `CF-Connecting-IP` (restore it at the proxy), SSL mode "Full (strict)", WebSockets allowed, large uploads may hit Cloudflare limits.
- Home servers: consider Cloudflare Tunnel or Tailscale instead of opening ports.
