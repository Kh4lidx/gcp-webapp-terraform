# GCP Web App Infrastructure

Terraform code for running a containerized web app on Google Cloud, built as a training project.

![Architecture](docs/architecture.png)

## Features

- Custom VPC with VMs that have no public IP
- Global HTTP load balancer as the only public entry point
- Cloud NAT for outbound access
- Regional managed instance group with autohealing, autoscaling and rolling updates
- SSH only through Identity-Aware Proxy, with OS Login
- Dedicated service account with repository-level image access
- Container-Optimized OS and immutable image tags
- Uptime check, email alerts and a dashboard

## Design decisions

**VMs with a managed instance group instead of Cloud Run.** I wanted hands-on experience creating VMs and securing them without public IPs, using Cloud NAT and load balancing. For a small real-world app, Cloud Run would usually be simpler.

## Usage

Requirements: Terraform 1.5+, the gcloud CLI, Docker, and a GCP project with billing enabled. These resources incur costs.

Your app (not included) must listen on `0.0.0.0:9090` and return 200 on `/healthz`.

```bash
cp terraform.tfvars.example terraform.tfvars   # set project ID and alert email
terraform init
terraform apply -target=google_artifact_registry_repository.apps

IMAGE=europe-north2-docker.pkg.dev/PROJECT_ID/apps/webapp:v1
gcloud auth configure-docker europe-north2-docker.pkg.dev
docker build --platform linux/amd64 -t $IMAGE .
docker push $IMAGE

terraform apply
```

## Remote state (optional)

```bash
cd bootstrap && terraform init && terraform apply -var project_id=PROJECT_ID && cd ..
cp backend.tf.example backend.tf   # set the bucket name
terraform init -migrate-state
```

## Known limitations

- HTTP only. HTTPS needs a domain and certificate.
- Terraform state is local unless the remote backend is enabled.

## AI assistance

I used AI assistance for the monitoring setup and the startup script.
