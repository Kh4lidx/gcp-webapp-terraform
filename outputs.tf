output "app_url" {
  value = "http://${google_compute_global_address.lb.address}"
}

output "image" {
  description = "Push your Docker image to this address"
  value       = local.image
}
