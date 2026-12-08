#ALL ROLES WRITTEN INDEPENDENTLY
# (following the principle of least privilege)

resource "aws_iam_policy" "Task_Exec_policy" {
  name        = "Task-Execution-policy"
  path        = "/"
  description = "Least priviledges to ecs to pull image from ECR and access secrets"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchCheckLayerAvailability"
        ]
        Effect   = "Allow"
        Resource = "*"
      },
      {
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Effect   = "Allow"
        Resource = "*"
      },
      {
        "Effect" : "Allow",
        "Action" : [
          "ecr:GetAuthorizationToken",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ],
        "Resource" : "*"
      },
    ]
  })
}


#IAM role & attachment

resource "aws_iam_role" "task_exec_role" {
  name               = "Task-execution-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role_policy_attachment" "task_exec_role_attach" {
  role       = aws_iam_role.task_exec_role.name
  policy_arn = aws_iam_policy.Task_Exec_policy.arn
}

#IAM assume role POLICY DOCUMENT

data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

#S3 STATE LOCKING - Github

resource "aws_iam_policy" "state_lock_policy" {
  name        = "state-lock-policy"
  description = "Permissions for identities running Terraform to access S3 state and lock files"

  policy = jsonencode({
    "Version" : "2012-10-17",
    "Statement" : [
      {
        "Effect" : "Allow",
        "Action" : "s3:ListBucket",
        "Resource" : "arn:aws:s3:::ecs-terraform-state-ab-2026",
        "Condition" : {
          "StringEquals" : {
            "s3:prefix" : "terraform/"
          }
        }
      },
      {
        "Effect" : "Allow",
        "Action" : ["s3:GetObject", "s3:PutObject"],
        "Resource" : [
          "arn:aws:s3:::ecs-terraform-state-ab-2026/terraform/state"
        ]
      },
      {
        "Effect" : "Allow",
        "Action" : ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"],
        "Resource" : [
        "arn:aws:s3:::ecs-terraform-state-ab-2026/terraform/state.tflock"]
      }
    ]
  })

}

#Github OIDC

resource "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = ["sts.amazonaws.com"]

  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}


#Github Assume Role

data "aws_iam_policy_document" "github_assume_role" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:Amin-Bou/ECS-project:ref:refs/heads/main"] #replace with your own specific repo and branch
    }

    condition {
      test     = "StringEquals" #StringEquals is more restrictive which is better in this case
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

#Github_role

resource "aws_iam_role" "github_role" {
  name               = "Github-role"
  description        = "Github role for state file access"
  assume_role_policy = data.aws_iam_policy_document.github_assume_role.json
}

#Github_attachment_role

resource "aws_iam_role_policy_attachment" "github_role_policy_attach" {
  role       = aws_iam_role.github_role.name
  policy_arn = aws_iam_policy.state_lock_policy.arn
}
