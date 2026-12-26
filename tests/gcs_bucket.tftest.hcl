mock_provider "google" {}

run "rejects_empty_project" {
  command = plan
  variables {
    project_id = ""
  }
  expect_failures = [var.project_id]
}

run "rejects_blank_location" {
  command = plan
  variables {
    location = " "
  }
  expect_failures = [var.location]
}

run "rejects_fractional_versions" {
  command = plan
  variables {
    noncurrent_versions_to_keep = 1.5
  }
  expect_failures = [var.noncurrent_versions_to_keep]
}

run "rejects_fractional_seconds" {
  command = plan
  variables {
    soft_delete_retention_seconds = 604800.5
  }
  expect_failures = [var.soft_delete_retention_seconds]
}

variables {
  name       = "test-bucket-123"
  project_id = "test-project"
  location   = "EU"
}

run "secure_defaults" {
  command = plan

  assert {
    condition     = google_storage_bucket.this.uniform_bucket_level_access == true
    error_message = "Uniform bucket-level access must be on."
  }
  assert {
    condition     = google_storage_bucket.this.public_access_prevention == "enforced"
    error_message = "Public access prevention must be enforced."
  }
  assert {
    condition     = google_storage_bucket.this.versioning[0].enabled == true
    error_message = "Versioning must be on by default."
  }
  assert {
    condition     = google_storage_bucket.this.force_destroy == false
    error_message = "Destroying a nonempty bucket must require an explicit opt-in."
  }
  assert {
    condition     = length(google_storage_bucket.this.lifecycle_rule) == 0
    error_message = "No lifecycle rule unless requested."
  }
  assert {
    condition     = google_storage_bucket.this.encryption[0].customer_supplied_encryption_enforcement_config[0].restriction_mode == "FullyRestricted"
    error_message = "Customer-supplied encryption keys (CSEK) must be blocked."
  }
  assert {
    condition     = google_storage_bucket.this.encryption[0].default_kms_key_name == null
    error_message = "Google-managed keys by default."
  }
  assert {
    condition     = google_storage_bucket.this.soft_delete_policy[0].retention_duration_seconds == 604800
    error_message = "Soft delete must keep objects for 7 days by default."
  }
}

run "keeps_n_noncurrent_versions" {
  command = plan

  variables {
    noncurrent_versions_to_keep = 10
  }

  assert {
    condition     = one([for c in google_storage_bucket.this.lifecycle_rule[0].condition : c.num_newer_versions]) == 11
    error_message = "Lifecycle rule must keep 10 noncurrent versions (num_newer_versions counts the live version)."
  }
  assert {
    condition     = one(one(google_storage_bucket.this.lifecycle_rule).action).type == "Delete"
    error_message = "The cleanup rule must delete older versions."
  }
  assert {
    condition     = one(one(google_storage_bucket.this.lifecycle_rule).condition).with_state == "ARCHIVED"
    error_message = "The cleanup rule must apply only to archived versions."
  }
}

run "uses_cmek_when_set" {
  command = plan

  variables {
    location     = "US-EAST1"
    kms_key_name = "projects/test-project/locations/us-east1/keyRings/test/cryptoKeys/test"
  }

  assert {
    condition     = google_storage_bucket.this.encryption[0].default_kms_key_name == var.kms_key_name
    error_message = "The CMEK key must be the bucket's default key."
  }
  assert {
    condition     = google_storage_bucket.this.encryption[0].customer_supplied_encryption_enforcement_config[0].restriction_mode == "FullyRestricted"
    error_message = "CSEK must stay blocked when CMEK is used."
  }
}

run "rejects_bad_bucket_name" {
  command = plan

  variables {
    name = "Bad_Name"
  }

  expect_failures = [var.name]
}

run "rejects_goog_bucket_name" {
  command = plan

  variables {
    name = "goog-bucket-123"
  }

  expect_failures = [var.name]
}

run "rejects_bad_label" {
  command = plan

  variables {
    labels = { Owner = "me" }
  }

  expect_failures = [var.labels]
}

run "rejects_zero_versions" {
  command = plan

  variables {
    noncurrent_versions_to_keep = 0
  }

  expect_failures = [var.noncurrent_versions_to_keep]
}

run "rejects_bad_soft_delete" {
  command = plan

  variables {
    soft_delete_retention_seconds = 3600
  }

  expect_failures = [var.soft_delete_retention_seconds]
}
