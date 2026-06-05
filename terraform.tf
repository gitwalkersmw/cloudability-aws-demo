terraform {
  required_version = ">= 1.9.0"

  cloud {
    organization = "swalker-demos"

    workspaces {
      name = "gcp-demo"
    }
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}
