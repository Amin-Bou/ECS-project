# ECS-project

Terraform and GitHub Actions setup that runs the Threat Composer web app on AWS ECS Fargate.

<img width="4067" height="2588" alt="Cloud Architecture" src="https://github.com/user-attachments/assets/8aa3e80c-a256-45c5-b61c-505d615bb57d" />

The app is a React single-page app (in `src/ecs-assignment`) packaged as a Docker image. Terraform builds the AWS side: a VPC, an HTTPS load balancer, an ECS Fargate service, a private image registry and DNS at `ecs.aminbourenane.com`. Two GitHub Actions workflows build and deploy the app and run Terraform.

Status: the Terraform and both workflows are written. They have not yet been run end to end against AWS, so the verification section below is still to be filled in with real evidence.

## Table of contents

- [Architecture](#architecture)
- [Deployment verification](#deployment-verification)
- [Repository structure](#repository-structure)
- [Infrastructure components](#infrastructure-components)
- [CI/CD pipeline](#cicd-pipeline)
- [Tech stack](#tech-stack)
- [Terraform design](#terraform-design)
- [Prerequisites](#prerequisites)
- [Run locally](#run-locally)
- [Deploy](#deploy)
- [Configuration](#configuration)
- [Scripts](#scripts)
- [Security considerations](#security-considerations)
- [Key learnings](#key-learnings)
- [Future improvements](#future-improvements)

## Architecture

Traffic flow, from a browser to a container:

1. A browser requests `https://ecs.aminbourenane.com`. A Route 53 alias record points that name at the Application Load Balancer.
2. The load balancer sits in two public subnets (one per availability zone). It serves HTTPS on port 443 with an ACM certificate and redirects port 80 to 443.
3. It forwards requests to a target group of IP targets on port 3000.
4. The targets are Fargate tasks running in two private subnets. Their security group only accepts port 3000 from the load balancer's security group.
5. The tasks reach the internet (to pull images and send logs) through a NAT gateway in each availability zone.

## Deployment verification

Once the stack has been applied and the app pipeline has run, these checks show it works. Screenshots of each go here after the first full test.

- ECS service shows 3 running tasks.
- Target group shows all targets `healthy`.
- CloudWatch log group `/ecs/threatcomposer` has log streams.
- `https://ecs.aminbourenane.com` loads with a valid certificate.
- `http://ecs.aminbourenane.com` redirects to HTTPS.
- A GitHub Actions run of `app-pipeline.yml` ends green.

## Repository structure

```
.
├── .github/workflows/
│   ├── app-pipeline.yml     # build, scan, push, deploy the app
│   └── terraform.yml        # plan on pull requests, manual apply
├── Dockerfile               # two-stage build: yarn build, then serve the static files
├── modules/                 # Terraform root module
│   ├── modules.tf           # wires the child modules together
│   ├── provider.tf          # AWS provider ~> 6.0
│   ├── s3_backend.tf        # remote state backend (commented out until bootstrapped)
│   ├── variables.tf
│   ├── acm/                 # TLS certificate, validated through DNS
│   ├── alb/                 # load balancer, listeners, target group
│   ├── backend/             # S3 bucket that holds Terraform state
│   ├── dns/                 # Route 53 hosted zone and alias record
│   ├── ecr/                 # image registry
│   ├── ecs_cluster/
│   ├── ecs_service/
│   ├── ecs_task_definition/ # container, CPU/memory, logging, health check
│   ├── IAM/                 # task execution role, GitHub OIDC role
│   ├── networking/          # VPC, subnets, gateways, route tables
│   └── security_groups/
└── src/ecs-assignment/      # the React app (Threat Composer)
```

## Infrastructure components

The network is one VPC with two public and two private subnets across two availability zones (eu-west-2a and eu-west-2b). An internet gateway serves the public subnets. Each private subnet has its own route table with a default route to a NAT gateway that sits in the public subnet of the same zone.

There are two security groups. The load balancer group allows ports 80 and 443 from anywhere. The task group allows port 3000 only from the load balancer group. Both allow all outbound traffic.

The load balancer is an internet-facing Application Load Balancer with deletion protection on. Its HTTPS listener (443) uses an ACM certificate for `ecs.aminbourenane.com`, validated with a DNS record that Terraform creates. The HTTP listener (80) sends a permanent redirect to HTTPS.

DNS is a Route 53 hosted zone for `aminbourenane.com` (protected with `prevent_destroy`) and an alias `A` record for `ecs.aminbourenane.com` that points at the load balancer.

Images are stored in a private ECR repository with scan on push and AES256 encryption. An ECS cluster and a Fargate service named `fargate_tc` run 3 tasks in the private subnets, with a 90-second health check grace period. The task definition gives each task 256 CPU units and 512 MB of memory, maps container port 3000, and sends logs to CloudWatch (`/ecs/threatcomposer`, 30-day retention).

The task execution role can pull from ECR, write logs and read Secrets Manager values. GitHub Actions uses a separate role, assumed through an OpenID Connect provider instead of stored access keys.

Terraform state goes in an S3 bucket with versioning, AES256 encryption and all public access blocked. The backend block that uses it is in `modules/s3_backend.tf`, commented out until the bucket exists.

## CI/CD pipeline

Both workflows are kept to one job each and log in to AWS through OIDC, so no AWS keys are stored in GitHub.

`app-pipeline.yml` runs on a push to `main` that changes `src/` or the `Dockerfile`, or when started by hand.

1. Build the image, tag it with the commit SHA and push it to ECR.
2. Download the current task definition, swap in the new image, and register it as a new revision.
3. Update the ECS service and wait until it is stable. If the new tasks don't become healthy, the run fails.

`terraform.yml` runs on pull requests that change `modules/`, and when started by hand.

1. `terraform init`, `fmt -check`, `validate` and `plan`.
2. Apply, but only when started by hand on `main`. Pull requests stop at plan.

## Tech stack

| Area | Tools |
|---|---|
| Cloud | AWS: VPC, ECS Fargate, ECR, Application Load Balancer, ACM, Route 53, CloudWatch Logs, S3, IAM |
| Infrastructure as code | Terraform with the AWS provider (`~> 6.0`) |
| CI/CD | GitHub Actions with OIDC |
| App and packaging | React (`react-scripts`), Node 20, yarn, Docker |

## Terraform design

- The root module is `modules/`. It calls one child module per concern (networking, security groups, ALB, and so on) from `modules.tf`.
- Modules talk to each other only through outputs and input variables, for example the ALB module takes the VPC and subnet IDs from the networking module.
- The ECS service uses `depends_on` on the ALB module, so the listeners exist before the service registers its tasks.
- Environment-specific values (CIDR ranges, availability zones, region, ECR repository name) are variables. They live in `terraform.tfvars`, which is git-ignored.

## Prerequisites

- An AWS account and credentials that can create the resources above.
- Terraform. CI uses 1.14.6.
- Docker, to build the image.
- Node 20 and yarn, to run the app without Docker.
- A domain managed in Route 53, or the ability to point your registrar at the nameservers of the hosted zone Terraform creates.

## Run locally

Without Docker:

```bash
cd src/ecs-assignment
yarn install
yarn start
```

With Docker, from the repository root:

```bash
docker build -t ecs-project .
docker run --rm -p 3000:3000 ecs-project
```

Then open http://localhost:3000. The container serves the built app on port 3000.

## Deploy

1. Create `modules/terraform.tfvars` with a value for every variable in `modules/variables.tf`.
2. From `modules/`, run `terraform init`, then `terraform plan`, and read the plan before running `terraform apply`.
3. After the hosted zone is created, point your registrar's nameservers at the zone's `name_servers` output. Otherwise certificate validation waits until it times out.
4. Set the GitHub variables below, then push a change to `src/` (or run the app pipeline by hand) to build and deploy the image.

## Configuration

The workflows read these repository variables (Settings → Secrets and variables → Actions → Variables). None are secrets, but they are specific to one AWS account.

| Variable | Required | What it is |
|---|---|---|
| `AWS_REGION` | yes | Region the stack runs in |
| `AWS_ROLE_ARN` | yes | ARN of the IAM role GitHub Actions assumes |
| `ECR_REPOSITORY` | yes | ECR repository name (the `ecr_rep_name` value) |
| `ECS_CLUSTER` | yes | `Threat-composer-cluster` |
| `ECS_SERVICE` | yes | `fargate_tc` |
| `ECS_TASK_FAMILY` | yes | `threat-composter-task-def` (spelled that way in the Terraform) |
| `CONTAINER_NAME` | yes | `tc-app` |
| `CIDR_RANGE_VPC`, `CIDR_SUBNET_PUBLIC_1`, `CIDR_SUBNET_PUBLIC_2`, `CIDR_SUBNET_PRIVATE_1`, `CIDR_SUBNET_PRIVATE_2`, `AZ1`, `AZ2` | yes, for `terraform.yml` | Same values as in your local `terraform.tfvars`. The workflow passes them to Terraform as `TF_VAR_` environment variables, because `terraform.tfvars` is git-ignored |

## Scripts

| Command | What it does |
|---|---|
| `yarn start` | Run the app locally with hot reload (from `src/ecs-assignment`) |
| `yarn build` | Build the production bundle into `build/` |
| `yarn test` | Run the app's tests |
| `terraform fmt -recursive` | Format the Terraform code (CI fails if files aren't formatted) |
| `terraform validate` | Check the configuration is valid |
| `terraform plan` | Show what would change |

## Security considerations

- No long-lived AWS keys. GitHub Actions gets short-lived credentials through OIDC.
- Tasks run in private subnets and accept traffic only from the load balancer.
- The state bucket is encrypted, versioned and blocks all public access.
- `terraform.tfvars` and Terraform state files are git-ignored, so values specific to the AWS account stay out of the repository.
- The app pipeline tags each image with the commit SHA instead of `latest`.
- Pull requests can only plan. Apply needs someone to start the workflow by hand on `main`.

## Key learnings

- Two modules that need each other's outputs (certificate and DNS) create a dependency cycle. The fix was to decide which resource must exist first: the hosted zone before the certificate, the alias record after the load balancer.
- NAT gateways have to sit in public subnets, and every subnet needs a route table before traffic can flow.
- A typo in an IAM trust policy gives no obvious error. The principal has to be `ecs-tasks.amazonaws.com`, and with any other spelling ECS can't assume the role.
- OIDC means no AWS keys in GitHub, but the role's trust policy has to match the repository (and environment) exactly.
- Tagging each image with its commit SHA means a rollback is just deploying an older tag.

## Future improvements

- Add a manual destroy workflow with a typed confirmation.
- Build the pipeline up: an approval gate before apply, an image scan (Trivy), Terraform linting and security scanning (TFLint, Checkov), and actions pinned to commit SHAs.
- Move the HTTPS listener from `ELBSecurityPolicy-2016-08` to a current TLS policy.
- Narrow the task execution role's Secrets Manager permission from all secrets to the ones the app uses.
- Enable the ALB access logs (the block exists in `modules/alb/main.tf` and is commented out until the bucket policy is added).
- Add autoscaling for the service and a CloudWatch alarm for unhealthy targets.
- Support more than one environment (dev and prod).
