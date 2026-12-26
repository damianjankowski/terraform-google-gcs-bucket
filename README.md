# Google Cloud Storage bucket

Creates one GCS bucket with uniform bucket-level access and public access prevention enforced. Object versioning is enabled, soft delete retains deleted data for seven days, and new objects cannot use customer-supplied encryption keys.

## Usage

Requires Terraform 1.17.3 or later and the `hashicorp/google` provider 8.12.0 or later. Replace `RELEASE_TAG` with the [published tag](https://github.com/damianjankowski/terraform-google-gcs-bucket/tags) you intend to deploy. Configure Google credentials in the calling project and replace the example project ID and bucket name before applying.

```hcl
module "bucket" {
  source = "git::https://github.com/damianjankowski/terraform-google-gcs-bucket.git?ref=RELEASE_TAG"

  name       = "my-project-123-state"
  project_id = "my-project-123"
  location   = "EU"
}
```

**Upgrading from `v0.2.0`:** First change `ref=v0.2.0` to the new release tag and update the calling project's Terraform and provider constraints if needed. Then run `terraform init -upgrade` in the calling project. Terraform does not advance a pinned Git tag automatically.

The module exports `name`, `url` (a `gs://` URL), and `self_link` (HTTPS).

| Optional input | Default | Effect |
| --- | --- | --- |
| `storage_class` | `"STANDARD"` | Default object storage class; also accepts `NEARLINE`, `COLDLINE`, and `ARCHIVE`. |
| `labels` | `{}` | Labels applied to the bucket. |
| `versioning_enabled` | `true` | Keeps older object generations when objects are overwritten or deleted. |
| `noncurrent_versions_to_keep` | `null` | No cleanup rule by default. A positive integer adds a rule to delete older archived versions. If there is no live version, one extra archived version is kept. |
| `soft_delete_retention_seconds` | `604800` | Whole seconds from 604800 to 7776000 (7–90 days); `0` disables soft delete and `null` omits the policy block. |
| `kms_key_name` | `null` | Google-managed encryption by default. To use CMEK, supply the full Cloud KMS key name and grant the bucket project's Cloud Storage service agent `roles/cloudkms.cryptoKeyEncrypterDecrypter` on that key. The [key ring location must match the bucket location](https://cloud.google.com/storage/docs/encryption/customer-managed-keys#restrictions): for a `US-EAST1` bucket, use a key such as `projects/my-project-123/locations/us-east1/keyRings/storage/cryptoKeys/objects`. |
| `force_destroy` | `false` | Set to `true` to allow Terraform to delete a nonempty bucket, including during replacement. |

Changing `name` or `location` replaces the bucket. For a Terraform state bucket, keep `force_destroy` disabled.

## Verify a release candidate

Use the Terraform version pinned in `mise.toml` for development. The tests use a mocked Google provider and do not need GCP credentials or create resources.

```sh
terraform fmt -check -recursive
terraform init -backend=false -input=false
terraform validate
terraform test
```
