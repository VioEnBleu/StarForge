---
name: file-uploads-storage
description: Handle file uploads and storage - multipart uploads, size/type validation, S3/R2/MinIO, signed URLs, images processing, serving files safely. Use for avatars, attachments, mod/asset uploads.
license: MIT
---
# File uploads & storage

## Upload path
- Small files: multipart form to the backend, stream to storage (don't buffer huge files in memory).
- Big files: **presigned URL** -> browser uploads directly to S3/R2/MinIO -> client tells backend "done" -> backend verifies.
- Show progress, allow cancel; resumable/chunked uploads for very large files (tus, S3 multipart).

## Validation (server side, always)
- Size limit enforced by the server/proxy (e.g. `client_max_body_size` in Nginx).
- Type by **content** (magic bytes: `file-type`, `python-magic`), not by extension or client MIME.
- Images: re-encode with sharp/Pillow (strips EXIF/GPS and malicious payloads), limit pixel dimensions.
- Archives (.zip, .jar mods): check size after extraction (zip bombs), reject path traversal entries (`../`), never execute uploaded files.

## Storage
- Random server-side names/keys (`uuid` + extension), original name stored in DB for display.
- Store outside the web root; serve via the app (auth check) or signed time-limited URLs.
- `Content-Disposition: attachment` for downloads of user content; correct `Content-Type`; `X-Content-Type-Options: nosniff`.
- Separate domain/bucket for user content if it's ever served inline (prevents XSS on your main domain).

## Housekeeping
Delete orphaned files (uploaded but never attached), lifecycle rules for temp uploads, backups for important files, quotas per user.
