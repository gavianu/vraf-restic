# vraf-restic

Minimal cross-platform backup infrastructure powered by Restic and Cloudflare R2. The first client wrapper supports Windows PowerShell.

## Configure deployment

In GitHub, open Settings → Secrets and variables → Actions. Use `.env.example` as a reference (GitHub Actions does not load it automatically).

- Secret: `CLOUDFLARE_API_TOKEN` — Cloudflare account-scoped API token with Workers R2 Storage Write permission.
- Variables: `CLOUDFLARE_ACCOUNT_ID`, `R2_BUCKET_NAME`, `R2_JURISDICTION` (`default` or `eu`, matching your existing bucket).

Open Actions → Deploy R2 bucket → Run workflow. The workflow checks the named bucket using the Cloudflare management API. If it exists, it exits successfully without modifying it. It creates a Standard bucket only on a confirmed bucket-not-found response. Authentication and other errors fail the workflow. It never deletes buckets or objects.

No AWS account, Terraform, Wrangler or Node.js required. S3 credentials and Restic encryption passwords are not needed for this deployment and should remain on the backup client.

Do not commit real credentials. `.env.example` is documentation only; a local `.env` is ignored by Git.

Cloudflare API: https://developers.cloudflare.com/api/resources/r2/subresources/buckets/

## Local client (Windows PowerShell)

Install Restic with `winget install --id restic.restic --exact`. Ensure `restic.exe` is available on PATH.

Copy `.env.example` to `.env` if you do not already have one. Fill in the Cloudflare account ID, bucket name, jurisdiction, S3 credentials and Restic password. Use unquoted `KEY=value` lines. Keep your existing password for an existing repository. The deployment API token is not needed locally.

The wrapper computes the S3 endpoint and Restic repository from the account ID, jurisdiction and bucket. Any old explicit `S3_ENDPOINT` and `RESTIC_REPOSITORY` entries are ignored. It forwards native arguments and returns the Restic exit code.

```powershell
.\scripts\restic.ps1 snapshots
.\scripts\restic.ps1 backup D:\restic-test
.\scripts\restic.ps1 restore latest --target D:\restic-restore-test
.\scripts\restic.ps1 check
```

Run `init` only for a new repository. Keep an offline copy of the encryption password. Scheduling and retention are not configured yet.
