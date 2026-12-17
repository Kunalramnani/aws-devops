# AWS DevOps Lab: Spring Boot + Jenkins + EKS + ECR + RDS + Prometheus/Grafana

An intermediate, modular, AWS-only DevOps project. Terraform provisions the AWS infrastructure; Jenkins builds and pushes the Spring Boot container to ECR and deploys it to EKS.

## Architecture

- **Networking:** VPC, two public subnets, two private subnets, Internet Gateway and one NAT Gateway.
- **CI/CD:** Jenkins on Amazon Linux 2023 EC2, with an instance profile (no long-lived AWS access keys).
- **Container registry:** Amazon ECR with immutable tags and image scanning.
- **Kubernetes:** Amazon EKS managed node group running in private subnets.
- **Database:** Private Amazon RDS for PostgreSQL; access is allowed only from the VPC private subnet CIDRs.
- **Application:** Java 17, Spring Boot, Maven, Docker, Actuator and Prometheus metrics.
- **Delivery:** Declarative Jenkins pipeline, Kubernetes Deployment/Service/Ingress, ConfigMap and Secret.
- **Observability:** ingress-nginx, kube-prometheus-stack, Prometheus, Grafana and ServiceMonitor.

> This is a learning environment, not a production reference architecture. NAT Gateway, EKS control plane, EC2, EKS worker nodes, RDS, EBS and load balancers incur charges. Review the cost and security notes before applying.

## Repository structure

```text
terraform/
├── aws/                         # AWS root module / environment entry point
│   ├── main.tf                  # Composes the reusable AWS modules
│   ├── providers.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
└── modules/aws/
    ├── networking/              # VPC, public/private subnets, IGW, NAT and routes
    ├── security/                # Jenkins and RDS security groups
    ├── jenkins/                 # EC2, IAM role/profile and Jenkins bootstrap
    ├── ecr/                     # ECR repository
    ├── eks/                     # EKS control plane, managed node group, add-ons and access
    └── rds/                     # Private PostgreSQL instance and subnet group
app/                             # Spring Boot source, tests and Dockerfile
kubernetes/                      # Namespace, Deployment, Service, Ingress and monitoring
monitoring/                      # kube-prometheus-stack Helm values
scripts/                         # Build, local deploy and cluster add-on installation
Jenkinsfile                      # Jenkins CI/CD pipeline
```

Run Terraform only from `terraform/aws`. The module directories are child modules and should not be applied directly.

## Prerequisites

Install:
- Terraform 1.6+
- AWS CLI v2
- Docker
- kubectl
- Helm 3
- Git
- Java 17 and Maven (optional for local build)

Configure AWS credentials and confirm the account:

```bash
aws configure
aws sts get-caller-identity
```

Choose an AWS region that supports the selected EKS Kubernetes version and the instance types you plan to use.

## 1. Provision AWS infrastructure

```bash
cd terraform/aws
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:
- Set `admin_cidr` to your current public IPv4 address with `/32` (for example, `203.0.113.10/32`). This restricts Jenkins UI and the EKS public API endpoint.
- Set a strong database password. Do not commit `terraform.tfvars`.
- Confirm `eks_cluster_version` is currently supported in your selected region. Change it if needed.

Then run:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output
```

The default configuration uses one NAT Gateway and two `t3.medium` EKS worker nodes. This is suitable for a lab but can still be costly. Adjust `eks_node_desired_size`, `eks_node_min_size`, `eks_node_max_size`, instance types and RDS class for your budget. A single NAT Gateway is a cost-saving lab choice and a single point of failure.

## 2. Connect to EKS

From your workstation (which must be within the `admin_cidr` configured above):

```bash
aws eks update-kubeconfig \
  --region ap-south-1 \
  --name aws-devops-lab-eks
kubectl get nodes
```

If you changed `aws_region` or `project_name`, use the matching Terraform outputs instead of the example names. The cluster has both private and public API access; the public endpoint is restricted to `admin_cidr`. Jenkins reaches the private endpoint from its EC2 instance inside the VPC.

## 3. Configure the application database URL

Get the private RDS endpoint:

```bash
terraform output -raw rds_endpoint
```

Update `kubernetes/configmap.yaml` so `DB_URL` points to that endpoint and database name, for example:

```yaml
DB_URL: "jdbc:postgresql://YOUR_RDS_ENDPOINT:5432/devopsdb"
```

Commit the ConfigMap change if this is a shared lab repository. The RDS endpoint is not a password, but keep database credentials in Jenkins credentials / Kubernetes Secrets, never in Git. The RDS security group allows PostgreSQL only from the VPC private subnet CIDRs; it is not publicly accessible.

## 4. Jenkins setup

Terraform bootstraps Jenkins, Java 17, Maven, Docker, AWS CLI and kubectl on the EC2 instance. The Jenkins EC2 instance profile can push to ECR and is granted EKS cluster access for this lab.

Get the Jenkins public IP:

```bash
cd terraform/aws
terraform output -raw jenkins_public_ip
```

Open `http://JENKINS_PUBLIC_IP:8080` from the administrator IP configured in `admin_cidr`. To retrieve the initial Jenkins password without opening SSH to the internet, use AWS Systems Manager Session Manager:

```bash
aws ssm start-session --target "$(terraform output -raw jenkins_instance_id)" --region ap-south-1
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

Complete the Jenkins setup wizard and install at least these plugins:
- Pipeline
- Git
- Credentials Binding
- Workspace Cleanup

Create Jenkins credentials of type **Secret text**:
- `db-username`
- `db-password`

Create a Pipeline-from-SCM job pointing to this repository and `Jenkinsfile`. The Jenkins host needs outbound internet access for Maven dependencies and Jenkins plugins; its private cluster connectivity is through the VPC.

**If you change `project_name` or `aws_region`, update the matching values at the top of `Jenkinsfile`:** `AWS_REGION`, `ECR_REPOSITORY` and `EKS_CLUSTER_NAME`. Defaults are `ap-south-1`, `aws-devops-lab-app` and `aws-devops-lab-eks`.

The EKS module creates an EKS access entry and cluster-admin access policy association for the Jenkins EC2 role so this lab pipeline can deploy. This is intentionally broad for learning; in a shared or production cluster, replace it with namespace-scoped Kubernetes permissions and a narrower IAM policy.

## 5. Build and test locally

```bash
cd ../../app
mvn -B clean test
docker build -t devops-app:local .
```

The application uses the configured PostgreSQL datasource. For a local run, provide a reachable PostgreSQL database and environment variables:

```bash
docker run --rm -p 8080:8080 \
  -e DB_URL='jdbc:postgresql://HOST:5432/devopsdb' \
  -e DB_USERNAME='dbadmin' \
  -e DB_PASSWORD='change-me' \
  devops-app:local
```

Endpoints:
- `GET /api/hello`
- `GET /actuator/health`
- `GET /actuator/health/readiness`
- `GET /actuator/health/liveness`
- `GET /actuator/prometheus`

## 6. CI/CD flow

Push the project to your Git repository and trigger the Jenkins pipeline. It:

1. Checks out the source.
2. Runs Maven tests.
3. Builds a Docker image tagged with the Git commit SHA.
4. Authenticates to ECR using the EC2 instance profile and pushes the image.
5. Updates kubeconfig for the EKS cluster.
6. Applies the namespace, ConfigMap and database Secret.
7. Applies the Kubernetes Deployment/Service/Ingress and updates the Deployment image to the immutable ECR tag.
8. Waits for the Kubernetes rollout.

EKS worker nodes have the ECR read-only IAM policy, so Kubernetes does not need an ECR image-pull secret. The Jenkins pipeline creates the database Secret from Jenkins credentials at deploy time.

## 7. Install ingress and monitoring add-ons

After EKS is ready, from the repository root run:

```bash
./scripts/install-cluster-addons.sh
```

This installs ingress-nginx with an internet-facing Network Load Balancer, installs kube-prometheus-stack, and applies the app ServiceMonitor. Check the ingress controller service for its external address:

```bash
kubectl get svc -n ingress-nginx
kubectl get ingress -n devops
```

The Ingress manifest has no host restriction. For a real domain, configure DNS to the load balancer hostname and add TLS before exposing a production workload.

Access Grafana locally:

```bash
kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
```

Open `http://localhost:3000`. Retrieve the chart-generated admin password:

```bash
kubectl get secret -n monitoring monitoring-grafana \
  -o jsonpath="{.data.admin-password}" | base64 -d; echo
```

Access Prometheus:

```bash
kubectl port-forward -n monitoring \
  svc/monitoring-kube-prometheus-prometheus 9090:9090
```

## 8. Useful checks

```bash
kubectl get nodes
kubectl get all -n devops
kubectl get ingress -n devops
kubectl rollout status deployment/devops-app -n devops
kubectl logs deployment/devops-app -n devops
```

For a local application smoke test:

```bash
kubectl port-forward -n devops svc/devops-service 8080:80
curl http://localhost:8080/api/hello
curl http://localhost:8080/actuator/health
```

## Security and cost notes

- Do not commit `terraform.tfvars`, `.tfstate`, `.tfplan`, real Kubernetes Secrets, passwords, or Jenkins credentials. Terraform state contains sensitive values; use encrypted remote state with locking for team usage.
- RDS is private. Never add `0.0.0.0/0` to its ingress rules.
- Jenkins and the EKS public API are restricted to `admin_cidr`. Prefer SSM Session Manager over SSH.
- Jenkins has cluster-admin in this lab only. Use least-privilege IAM and namespace-scoped RBAC for production.
- The Jenkins EC2 host and EKS node group are lab-sized. Harden, patch, back up and monitor them before any real workload.
- The NAT Gateway, EKS cluster, EC2 instances, RDS and NLB incur ongoing charges. Destroy the environment when finished.

## Cleanup

Remove Kubernetes add-ons / load balancer first if desired, then destroy Terraform resources:

```bash
helm uninstall monitoring -n monitoring || true
helm uninstall ingress-nginx -n ingress-nginx || true
cd terraform/aws
terraform destroy
```

Review the plan carefully before confirming destruction. Terraform only destroys resources tracked in its state; remove any manually created resources separately.
