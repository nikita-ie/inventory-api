variable "alert_email" {
  description = "Email address that receives alarm notifications"
  type        = string
}

# ---------- Application logs ----------
resource "aws_cloudwatch_log_group" "api" {
  name              = "/inventory/api"
  retention_in_days = 7
}

resource "aws_iam_role_policy" "ec2_logs" {
  name = "write-app-logs"
  role = aws_iam_role.ec2.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
      Resource = "${aws_cloudwatch_log_group.api.arn}:*"
    }]
  })
}

resource "aws_cloudwatch_log_metric_filter" "errors" {
  name           = "inventory-api-errors"
  log_group_name = aws_cloudwatch_log_group.api.name
  pattern        = "ERROR"

  metric_transformation {
    name      = "ErrorCount"
    namespace = "InventoryApi"
    value     = "1"
  }
}

# ---------- Notifications ----------
resource "aws_sns_topic" "alerts" {
  name = "inventory-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ---------- Alarms ----------
locals {
  alarms = {
    ec2-status-check = {
      namespace  = "AWS/EC2", metric = "StatusCheckFailed", stat = "Maximum",
      period     = 60, periods = 2, threshold = 0, comparison = "GreaterThanThreshold",
      dimensions = { InstanceId = aws_instance.app.id }
    }
    ec2-high-cpu = {
      namespace  = "AWS/EC2", metric = "CPUUtilization", stat = "Average",
      period     = 300, periods = 3, threshold = 80, comparison = "GreaterThanThreshold",
      dimensions = { InstanceId = aws_instance.app.id }
    }
    rds-low-storage = {
      namespace  = "AWS/RDS", metric = "FreeStorageSpace", stat = "Minimum",
      period     = 300, periods = 1, threshold = 2147483648, comparison = "LessThanThreshold",
      dimensions = { DBInstanceIdentifier = "inventory-db" }
    }
    app-errors = {
      namespace  = "InventoryApi", metric = "ErrorCount", stat = "Sum",
      period     = 300, periods = 1, threshold = 0, comparison = "GreaterThanThreshold",
      dimensions = {}
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "all" {
  for_each = local.alarms

  alarm_name          = "inventory-${each.key}"
  namespace           = each.value.namespace
  metric_name         = each.value.metric
  dimensions          = each.value.dimensions
  statistic           = each.value.stat
  period              = each.value.period
  evaluation_periods  = each.value.periods
  threshold           = each.value.threshold
  comparison_operator = each.value.comparison
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}

# ---------- Dashboard ----------
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "inventory"
  dashboard_body = jsonencode({
    widgets = [
      for i, w in [
        { title = "EC2 CPU %", metric = ["AWS/EC2", "CPUUtilization", "InstanceId", aws_instance.app.id], stat = "Average" },
        { title = "RDS CPU %", metric = ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", "inventory-db"], stat = "Average" },
        { title = "RDS connections", metric = ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", "inventory-db"], stat = "Average" },
        { title = "App errors", metric = ["InventoryApi", "ErrorCount"], stat = "Sum" },
        ] : {
        type   = "metric"
        x      = (i % 2) * 12
        y      = floor(i / 2) * 6
        width  = 12
        height = 6
        properties = {
          title   = w.title
          region  = "ap-southeast-2"
          metrics = [w.metric]
          stat    = w.stat
          period  = 300
        }
      }
    ]
  })
}
