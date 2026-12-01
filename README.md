# vraf-restic

Minimal cross-platform backup infrastructure powered by Restic and Cloudflare R2. This version provisions the bucket only; Restic installation and backup scripts will follow separately.

## Configure deployment

In GitHub, open Settings → Secrets and variables → Actions. Use `.env.example` as a reference (GitHub Actions does not load it automatically).

- Secret: `CLOUDFLARE_API_TOKEN` — Cloudflare account-scoped API token with Workers R2 Storage Write permission.
- Variables: `CLOUDFLARE_ACCOUNT_ID`, `R2_BUCKET_NAME`, `R2_JURISDICTION` (`default` or `eu`, matching your existing bucket).

Open Actions → Deploy R2 bucket → Run workflow. The workflow checks the named bucket using the Cloudflare management API. If it exists, it exits successfully without modifying it. It creates a Standard bucket only on a confirmed bucket-not-found response. Authentication and other errors fail the workflow. It never deletes buckets or objects.

No AWS account, Terraform, Wrangler or Node.js required. S3 credentials and Restic encryption passwords are not needed for this deployment and should remain on the backup client.

Do not commit real credentials. `.env.example` is documentation only; a local `.env` is ignored by Git.

Cloudflare API: https://developers.cloudflare.com/api/resources/r2/subresources/buckets/
