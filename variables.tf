variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "Default GCP region for regional resources"
  type        = string
  default     = "europe-north2"
}

variable "zone_suffixes" {
  description = "Zone letters inside the region (check they exist in your region)"
  type        = list(string)
  default     = ["a", "b"]
}

variable "app_port" {
  description = "Port the container listens on"
  type        = number
  default     = 9090
}

variable "image_tag" {
  description = "Docker image tag to deploy"
  type        = string
  default     = "v1"
}

variable "alert_email" {
  description = "Email address that receives monitoring alerts"
  type        = string
}
