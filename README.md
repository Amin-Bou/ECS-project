# ECS-project

Hosting AWS's open source Threat Composer app on ECS Fargate, built by hand first (ClickOps) and then with Terraform.

This is my first project on the [CoderCo](https://github.com/codercohq/ecs-assignment) course. So far I've built the infrastructure by clicking through the AWS console, then rebuilt it in Terraform. CI/CD is next.

![Threat Composer running at ecs.aminbourenane.com](images/app-live.png)

## Where it's at

| Stage                                          | Status |
| ---------------------------------------------- | ------ |
| Run the app locally and in Docker              | Done   |
| Build it by hand in the AWS console (ClickOps) | Done   |
| Rebuild it with Terraform                      | Done   |
| CI/CD with GitHub Actions                      | Next   |

## 1. ClickOps first

Before writing any `.tf` files, I built the whole thing manually in the console. I got to watch each resource being created, work out how task definitions and networking fit together, find where things failed, and read CloudWatch logs to learn what "healthy" looks like.

I wrote about it here: [my LinkedIn post](https://lnkd.in/p/efRiVy5p).

## 2. Terraform

Then I rebuilt it as code, split into modules under [`modules/`](modules/). The app was live at `https://ecs.aminbourenane.com` , running three Fargate tasks.

![Architecture diagram](https://github.com/user-attachments/assets/8aa3e80c-a256-45c5-b61c-505d615bb57d)

A request goes like this:

1. Route 53 points `ecs.aminbourenane.com` at an Application Load Balancer.
2. The load balancer sits in two public subnets. It serves HTTPS with an ACM certificate and redirects HTTP to HTTPS.
3. It forwards to Fargate tasks on port 3000 in two private subnets. The tasks only accept traffic from the load balancer's security group.
4. The tasks reach out through a NAT gateway in each availability zone.

The image lives in ECR (scanned on push), logs go to CloudWatch for 30 days, and Terraform state is set up to live in a versioned, encrypted S3 bucket.

### Proof

The ECS service with 3 of 3 tasks running and healthy:

![ECS service showing three healthy tasks](images/ecs-tasks.png)

The ECR repository Terraform created:

![ECR private repository](images/ecr-repository.png)

The running website:

![1797538901628](image/README/1797538901628.jpg)

## 3. CI/CD (what I plan to do)

None of this is written yet. I'm writing the workflows myself, in this order:

1. A Terraform check (`fmt` and `validate`) that runs on pull requests.
2. Logging in to AWS from GitHub Actions with OIDC, so no access keys are stored anywhere.
3. `terraform plan` on pull requests, with `apply` started by hand.
4. An app pipeline: build the image, tag it with the commit SHA, push to ECR, deploy to ECS and wait until it's stable.
5. A destroy workflow that makes me type a confirmation word.

After that: image scanning with Trivy, TFLint and Checkov, and an approval step before apply.

## Run it locally

### With Docker

You need Docker. From the repo root:

```bash
docker build -t threat-composer .
docker run --rm -p 3000:3000 threat-composer
```

Open [http://localhost:3000/workspaces/default/dashboard](http://localhost:3000/workspaces/default/dashboard). To check it from another terminal:

```bash
curl -i http://localhost:3000/health
```

Press `Ctrl+C` to stop the container.

### Without Docker

These are the steps from the assignment. You need Node and Yarn.

```bash
cd src/ecs-assignment
yarn install
yarn build
yarn global add serve
serve -s build
```

## Deploying with Terraform

Run Terraform from `modules/`. You need an AWS account, Terraform 1.10 or newer, and your own `terraform.tfvars` with the values listed in [`modules/variables.tf`](modules/variables.tf).

The domain and state bucket name are hard-coded to mine, so change those first. The state bucket is created by this same config, so on a fresh account keep [`modules/s3_backend.tf`](modules/s3_backend.tf) commented out for the first apply. After that:

```bash
terraform init -backend-config="region=eu-west-2"
terraform plan
terraform apply
```

The tasks run the `latest` image from ECR, so push one before expecting them to start.

NAT gateways, the load balancer and Fargate tasks cost money while they're running.

## Credits

The app is [Threat Composer](https://github.com/awslabs/threat-composer) by AWS. The assignment is from CoderCo.
