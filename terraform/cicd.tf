# Lets GitHub Actions deploy without any stored AWS keys (OIDC)

variable "github_sub" {
  description = "Exact OIDC subject allowed to deploy (main branch of your repo)"
  type        = string
}

data "aws_caller_identity" "current" {}

data "aws_ecr_repository" "app" {
  name = "inventory-api"
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

resource "aws_iam_role" "deploy" {
  name = "inventory-github-deploy"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = var.github_sub
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "deploy" {
  name = "push-and-deploy"
  role = aws_iam_role.deploy.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken", "ssm:GetCommandInvocation"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
        ]
        Resource = data.aws_ecr_repository.app.arn
      },
      {
        Effect = "Allow"
        Action = "ssm:SendCommand"
        Resource = [
          "arn:aws:ssm:ap-southeast-2::document/AWS-RunShellScript",
          "arn:aws:ec2:ap-southeast-2:${data.aws_caller_identity.current.account_id}:instance/${aws_instance.app.id}",
        ]
      },
    ]
  })
}

output "deploy_role_arn" {
  value = aws_iam_role.deploy.arn
}
