resource "google_monitoring_notification_channel" "email" {
  display_name = "webapp-email"
  type         = "email"
  labels = {
    email_address = var.alert_email
  }

  depends_on = [google_project_service.apis]
}

resource "google_monitoring_uptime_check_config" "webapp" {
  display_name = "webapp-uptime"
  timeout      = "10s"
  period       = "60s"

  http_check {
    path = "/healthz"
    port = 80
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = google_compute_global_address.lb.address
    }
  }
}

resource "google_monitoring_alert_policy" "uptime" {
  display_name          = "webapp is down"
  combiner              = "OR"
  notification_channels = [google_monitoring_notification_channel.email.id]

  conditions {
    display_name = "Uptime check failing"
    condition_threshold {
      filter          = "metric.type=\"monitoring.googleapis.com/uptime_check/check_passed\" AND resource.type=\"uptime_url\" AND metric.labels.check_id=\"${google_monitoring_uptime_check_config.webapp.uptime_check_id}\""
      comparison      = "COMPARISON_GT"
      threshold_value = 1
      duration        = "120s"

      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_NEXT_OLDER"
        cross_series_reducer = "REDUCE_COUNT_FALSE"
        group_by_fields      = ["resource.labels.host"]
      }
    }
  }
}

resource "google_monitoring_alert_policy" "errors_5xx" {
  display_name          = "webapp 5xx errors"
  combiner              = "OR"
  notification_channels = [google_monitoring_notification_channel.email.id]

  conditions {
    display_name = "More than 1 error per second"
    condition_threshold {
      filter          = "metric.type=\"loadbalancing.googleapis.com/https/request_count\" AND resource.type=\"https_lb_rule\" AND metric.labels.response_code_class=500"
      comparison      = "COMPARISON_GT"
      threshold_value = 1
      duration        = "300s"

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
      }
    }
  }

  depends_on = [google_compute_global_forwarding_rule.webapp]
}

resource "google_monitoring_dashboard" "webapp" {
  dashboard_json = jsonencode({
    displayName = "webapp"
    gridLayout = {
      columns = 2
      widgets = [for w in [
        {
          title   = "Requests per second"
          filter  = "metric.type=\"loadbalancing.googleapis.com/https/request_count\" resource.type=\"https_lb_rule\""
          aligner = "ALIGN_RATE"
          reducer = "REDUCE_SUM"
        },
        {
          title   = "VM CPU utilization"
          filter  = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" resource.type=\"gce_instance\""
          aligner = "ALIGN_MEAN"
          reducer = "REDUCE_MEAN"
        },
        ] : {
        title = w.title
        xyChart = {
          dataSets = [{
            timeSeriesQuery = {
              timeSeriesFilter = {
                filter = w.filter
                aggregation = {
                  alignmentPeriod    = "60s"
                  perSeriesAligner   = w.aligner
                  crossSeriesReducer = w.reducer
                }
              }
            }
          }]
        }
      }]
    }
  })

  depends_on = [google_project_service.apis]
}
