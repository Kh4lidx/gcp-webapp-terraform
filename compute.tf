resource "google_compute_region_instance_template" "webapp" {
  name_prefix  = "web-app-"
  region       = var.region
  machine_type = "e2-micro"
  tags         = ["webapp-ssh", "webapp-check"]

  labels = {
    environment = "dev"
  }

  disk {
    source_image = "cos-cloud/cos-stable"
    boot         = true
    auto_delete  = true
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.id
  }

  metadata = {
    enable-oslogin = "TRUE"
    startup-script = templatefile("${path.module}/startup.sh.tftpl", {
      registry_host = local.registry_host
      image         = local.image
      port          = var.app_port
    })
  }

  service_account {
    email  = google_service_account.webapp.email
    scopes = ["cloud-platform"]
  }

  lifecycle {
    create_before_destroy = true
  }
}

# More tolerant than the load balancer check to avoid recreating VMs too eagerly.
resource "google_compute_health_check" "autohealing" {
  name                = "webapp-autohealing"
  check_interval_sec  = 5
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 10

  http_health_check {
    request_path = "/healthz"
    port         = var.app_port
  }

  depends_on = [google_project_service.apis]
}

resource "google_compute_region_instance_group_manager" "webapp" {
  name                      = "webapp"
  base_instance_name        = "app"
  region                    = var.region
  distribution_policy_zones = local.zones

  version {
    instance_template = google_compute_region_instance_template.webapp.self_link
  }

  named_port {
    name = "http"
    port = var.app_port
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.autohealing.id
    initial_delay_sec = 300
  }

  update_policy {
    type           = "PROACTIVE"
    minimal_action = "REPLACE"
    # Regional MIGs require a surge of 0 or at least the number of zones.
    max_surge_fixed       = length(local.zones)
    max_unavailable_fixed = 0
  }

  depends_on = [
    google_compute_router_nat.nat,
    google_project_iam_member.webapp_sa_roles,
    google_artifact_registry_repository_iam_member.webapp_reader,
  ]
}

resource "google_compute_region_autoscaler" "webapp" {
  name   = "webapp-autoscaler"
  region = var.region
  target = google_compute_region_instance_group_manager.webapp.id

  autoscaling_policy {
    min_replicas    = 2
    max_replicas    = 4
    cooldown_period = 180

    cpu_utilization {
      target = 0.6
    }
  }
}
