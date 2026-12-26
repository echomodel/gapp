terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
  }
}

# Service account for the Cloud Run service
resource "google_service_account" "service" {
  project      = var.project_id
  account_id   = "${var.service_name}-sa"
  display_name = "${var.service_name} service account"
}

# The deployment's data bucket. It holds the app's data and nothing else:
# Terraform state and the record of each deploy live in the project's own
# gapp bucket, which the service account below is granted nothing on.
# A bucket that holds objects is never deleted (force_destroy is off).
resource "google_storage_bucket" "data" {
  project                     = var.project_id
  name                        = var.data_bucket
  location                    = "US"
  uniform_bucket_level_access = true
  labels                      = var.labels
}

# Cloud Run v2 service
resource "google_cloud_run_v2_service" "service" {
  project             = var.project_id
  name                = var.service_name
  location            = var.region
  deletion_protection = false
  labels              = var.labels

  template {
    service_account = google_service_account.service.email

    scaling {
      max_instance_count = var.max_instances
    }

    # GCS FUSE volume — always mounted, scoped to data/ prefix
    volumes {
      name = "solution-data"
      gcs {
        bucket        = google_storage_bucket.data.name
        read_only     = false
        mount_options = ["only-dir=data"]
      }
    }

    containers {
      image = var.image

      ports {
        container_port = 8080
      }

      resources {
        # CPU only while a request is handled: request-based billing. Without
        # it the provider picks instance-based billing, which charges for an
        # instance's idle time too.
        cpu_idle = true
        limits = {
          cpu    = var.cpu
          memory = var.memory
        }
      }

      # Data volume mount
      volume_mounts {
        name       = "solution-data"
        mount_path = "/mnt/data"
      }

      # Plain env vars
      dynamic "env" {
        for_each = var.env
        content {
          name  = env.key
          value = env.value
        }
      }

      # Secret-backed env vars
      dynamic "env" {
        for_each = var.secrets
        content {
          name = env.key
          value_source {
            secret_key_ref {
              secret  = env.value
              version = "latest"
            }
          }
        }
      }
    }
  }
}

# Grant service account access to each declared secret
resource "google_secret_manager_secret_iam_member" "declared_secret" {
  for_each  = toset(values(var.secrets))
  project   = var.project_id
  secret_id = each.value
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.service.email}"
}

# Grant service account access to the data bucket (always present —
# `data_bucket` is a required variable; see variables.tf)
resource "google_storage_bucket_iam_member" "data_bucket" {
  bucket = google_storage_bucket.data.name
  role   = "roles/storage.objectUser"
  member = "serviceAccount:${google_service_account.service.email}"
}

# Public access — explicit flag
resource "google_cloud_run_v2_service_iam_member" "public" {
  count    = var.public ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.service.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
