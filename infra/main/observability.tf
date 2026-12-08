# =====================================================
# VARIABLES DE OBSERVABILIDAD
# =====================================================

variable "log_retention_days" {
  description = "Dias que CloudWatch conserva los logs de la aplicacion"
  type        = number
  default     = 7
}

variable "cpu_alarm_threshold" {
  description = "Porcentaje de CPU promedio del ASG que activa la alarma"
  type        = number
  default     = 80
}

variable "memory_alarm_threshold" {
  description = "Porcentaje de memoria usada promedio del ASG que activa la alarma"
  type        = number
  default     = 80
}

variable "latency_p99_threshold_seconds" {
  description = "Latencia p99 maxima del ALB, en segundos"
  type        = number
  default     = 0.5
}

variable "alarm_actions" {
  description = "ARNs a notificar cuando una alarma pasa a ALARM"
  type        = list(string)
  default     = []
}

variable "codedeploy_traffic_control" {
  description = "Habilita el control de trafico durante los despliegues"
  type        = bool
  default     = true
}

# =====================================================
# VALORES LOCALES
# =====================================================

locals {
  cw_agent_ssm_param = "/${var.project_name}/cloudwatch-agent/config"
  app_log_group_name = "/${var.project_name}/calculadora"
  app_log_file_path  = "/var/log/calculadora/calculadora.log"

  obs_tags = {
    App         = var.project_name
    Environment = var.environment
  }
}

# =====================================================
# CONFIGURACION DEL CLOUDWATCH AGENT EN SSM
# =====================================================

resource "aws_ssm_parameter" "cloudwatch_agent_config" {
  name        = local.cw_agent_ssm_param
  description = "Configuracion del CloudWatch Agent (metricas y logs) para el ASG"
  type        = "String"
  tier        = "Standard"
  tags        = local.obs_tags

  value = jsonencode({
    agent = {
      metrics_collection_interval = 60
    }

    metrics = {
      namespace = "CWAgent"

      append_dimensions = {
        AutoScalingGroupName = "$${aws:AutoScalingGroupName}"
        InstanceId           = "$${aws:InstanceId}"
      }

      aggregation_dimensions = [["AutoScalingGroupName"]]

      metrics_collected = {
        mem = {
          measurement = ["used_percent", "available_percent"]
        }

        disk = {
          measurement = ["used_percent"]
          resources   = ["*"]
          drop_device = true
        }

        swap = {
          measurement = ["used_percent"]
        }
      }
    }

    logs = {
      logs_collected = {
        files = {
          collect_list = [
            {
              file_path       = local.app_log_file_path
              log_group_name  = local.app_log_group_name
              log_stream_name = "{instance_id}"
            }
          ]
        }
      }
    }
  })
}
# =====================================================
# PERMISOS IAM PARA CLOUDWATCH AGENT
# =====================================================

resource "aws_iam_role_policy_attachment" "ec2_cloudwatch_agent" {
  role       = aws_iam_role.ec2_app_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_policy" "ec2_read_cw_agent_config" {
  name        = "${var.project_name}-ec2-cw-agent-config-policy"
  description = "Permite a las instancias leer la configuracion del CloudWatch Agent"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect   = "Allow"
        Action   = "ssm:GetParameter"
        Resource = aws_ssm_parameter.cloudwatch_agent_config.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ec2_read_cw_agent_config" {
  role       = aws_iam_role.ec2_app_role.name
  policy_arn = aws_iam_policy.ec2_read_cw_agent_config.arn
}
# =====================================================
# CLOUDWATCH LOG GROUP
# =====================================================

resource "aws_cloudwatch_log_group" "app" {
  name              = local.app_log_group_name
  retention_in_days = var.log_retention_days
  tags              = local.obs_tags
}
# =====================================================
# ALARMAS DE CLOUDWATCH
# =====================================================

# Alarma 1: Errores HTTP 5xx
resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  alarm_name          = "gh-alb-5xx"
  alarm_description   = "Dispara si los targets del ALB devuelven al menos un HTTP 5xx en 1 minuto"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_Target_5XX_Count"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = var.alarm_actions
  tags                = local.obs_tags

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
    TargetGroup  = aws_lb_target_group.app_tg.arn_suffix
  }
}

# Alarma 2: Instancias saludables
resource "aws_cloudwatch_metric_alarm" "healthy_hosts" {
  alarm_name          = "gh-tg-healthy"
  alarm_description   = "Dispara si hay menos instancias sanas que el minimo del ASG"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HealthyHostCount"
  statistic           = "Minimum"
  period              = 60
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  threshold           = var.asg_min_size
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"
  alarm_actions       = var.alarm_actions
  tags                = local.obs_tags

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
    TargetGroup  = aws_lb_target_group.app_tg.arn_suffix
  }
}

# Alarma 3: Latencia p99
resource "aws_cloudwatch_metric_alarm" "latency_p99" {
  alarm_name          = "gh-alb-p99"
  alarm_description   = "Dispara si la latencia p99 del ALB supera el umbral (segundos)"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "TargetResponseTime"
  extended_statistic  = "p99"
  period              = 60
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  threshold           = var.latency_p99_threshold_seconds
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = var.alarm_actions
  tags                = local.obs_tags

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }
}

# Alarma 4: Uso elevado de CPU
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "gh-asg-cpu-high"
  alarm_description   = "Dispara si la CPU promedio del ASG supera el umbral"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  threshold           = var.cpu_alarm_threshold
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = var.alarm_actions
  tags                = local.obs_tags

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app_asg.name
  }
}

# Alarma 5: Uso elevado de memoria RAM
resource "aws_cloudwatch_metric_alarm" "memory_high" {
  alarm_name          = "gh-asg-mem-high"
  alarm_description   = "Dispara si la memoria usada promedio del ASG supera el umbral"
  namespace           = "CWAgent"
  metric_name         = "mem_used_percent"
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  threshold           = var.memory_alarm_threshold
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = var.alarm_actions
  tags                = local.obs_tags

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app_asg.name
  }
}
# =====================================================
# DASHBOARD DE CLOUDWATCH
# =====================================================

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "gh-miAppEstado"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          stat    = "Average"
          period  = 60
          title   = "CPU de las instancias (ASG) %"

          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", aws_autoscaling_group.app_asg.name, { label = "CPU %" }]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          stat    = "Average"
          period  = 60
          title   = "Memoria usada % (CWAgent)"

          metrics = [
            ["CWAgent", "mem_used_percent", "AutoScalingGroupName", aws_autoscaling_group.app_asg.name, { label = "mem_used %" }]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          stat    = "Sum"
          period  = 60
          title   = "Errores 5xx (del ALB)"

          metrics = [
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", aws_lb.main.arn_suffix, "TargetGroup", aws_lb_target_group.app_tg.arn_suffix, { label = "5xx" }]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6

        properties = {
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          stat    = "Minimum"
          period  = 60
          title   = "Instancias sanas en el target group"

          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", "TargetGroup", aws_lb_target_group.app_tg.arn_suffix, "LoadBalancer", aws_lb.main.arn_suffix, { label = "healthy" }]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6

        properties = {
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          stat    = "p99"
          period  = 60
          title   = "Latencia p99 (segundos)"

          metrics = [
            ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", aws_lb.main.arn_suffix, { label = "p99" }]
          ]
        }
      },
      {
        type   = "log"
        x      = 12
        y      = 12
        width  = 12
        height = 6

        properties = {
          view   = "table"
          region = var.aws_region
          title  = "Logs del contenedor calculadora"
          query  = "SOURCE '${local.app_log_group_name}' | fields @timestamp, @message | sort @timestamp desc | limit 50"
        }
      }
    ]
  })
}
# =====================================================
# OUTPUTS DE OBSERVABILIDAD
# =====================================================

output "cloudwatch_dashboard_name" {
  description = "Nombre del dashboard con el estado del sistema"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

output "app_log_group_name" {
  description = "Log group con los logs de los contenedores"
  value       = aws_cloudwatch_log_group.app.name
}

output "codedeploy_alarm_name" {
  description = "Alarma registrada en el deployment group para el rollback automatico"
  value       = aws_cloudwatch_metric_alarm.alb_5xx.alarm_name
}
