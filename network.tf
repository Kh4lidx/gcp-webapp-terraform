resource "google_compute_network" "vpc" {
  name                    = "webapp"
  auto_create_subnetworks = false

  depends_on = [google_project_service.apis]
}

resource "google_compute_subnetwork" "subnet" {
  name                     = "webapp-subnet"
  network                  = google_compute_network.vpc.id
  region                   = var.region
  ip_cidr_range            = "10.0.0.0/24"
  private_ip_google_access = true
}

# SSH is allowed only through Identity-Aware Proxy.
resource "google_compute_firewall" "iap_ssh" {
  name          = "webapp-allow-iap-ssh"
  network       = google_compute_network.vpc.id
  target_tags   = ["webapp-ssh"]
  source_ranges = ["35.235.240.0/20"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# Source ranges used by Google load balancers and health checks.
resource "google_compute_firewall" "lb_and_health" {
  name          = "webapp-allow-lb"
  network       = google_compute_network.vpc.id
  target_tags   = ["webapp-check"]
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]

  allow {
    protocol = "tcp"
    ports    = [tostring(var.app_port)]
  }
}

resource "google_compute_router" "router" {
  name    = "webapp-router"
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "nat" {
  name                               = "webapp-nat"
  router                             = google_compute_router.router.name
  region                             = google_compute_router.router.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.subnet.id
    source_ip_ranges_to_nat = ["PRIMARY_IP_RANGE"]
  }

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}
