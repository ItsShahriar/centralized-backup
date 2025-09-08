# Make the central account a delegated admin for AWS Backup
#resource "aws_organizations_delegated_administrator" "backup" {
#  provider             = aws.mgmt
#  account_id           = var.central_account_id
#  service_principal    = "backup.amazonaws.com"
#}



#locals {
#  central_vault_arn = aws_backup_vault.central.arn

#  backup_policy_json = jsonencode({
#    "plans" : {
#      "DailyBackupPlan" : {
#        "regions" : {
#          "@@assign" : ["eu-central-1"]
#        },
#        "rules" : {
#          "DailyRule" : {
#            "schedule_expression" : { "@@assign" : "cron(0 * ? * * *)" },  # Daily
#            "start_backup_window_minutes" : { "@@assign" : "60" },
#            "complete_backup_window_minutes" : { "@@assign" : "180" },
#            "target_backup_vault_name" : { "@@assign" : "Default" },
#            "lifecycle" : {
#              "delete_after_days" : { "@@assign" : "30" }
#            },
#            "copy_actions" : {
#              "${local.central_vault_arn}" : {
#                "target_backup_vault_arn" : { "@@assign" : "${local.central_vault_arn}" }
#              }
#            }
#          }
#        },
#        "selections" : {
#          "resources" : {
#            "TagAndTypeSelection" : {
#              "iam_role_arn" : { "@@assign" : "arn:aws:iam::$account:role/service-role/AWSBackupDefaultServiceRole" },

#              # Include only these resource types:
#              "resource_types" : {
#                "@@assign" : [
#                  "arn:aws:ec2:*:*:volume/*",         # EBS volumes
#                  "arn:aws:ec2:*:*:instance/*",       # EC2 instances
#                  "arn:aws:rds:*:*:db:*",             # RDS DBs
#                  "arn:aws:dynamodb:*:*:table/*",     # DynamoDB tables
#                  "arn:aws:s3:::*"                    # S3 buckets
#                ]
#              },

#              # Require Backup=true
#              "conditions" : {
#                "string_equals" : {
#                  "BackupTrue" : {
#                    "condition_key"   : { "@@assign" : "aws:ResourceTag/Backup" },
#                    "condition_value" : { "@@assign" : "true" }
#                  }
#                }
#              }
#            }
#          }
#        }
#      }
#    }
#  })
#}


#resource "aws_organizations_policy" "backup_policy" {
#  provider    = aws.mgmt
#  name        = "Org-Backup-Policy-CentralCopy"
#  description = "Back up tagged resources in member accounts and copy to central vault."
#  type        = "BACKUP_POLICY"
#  content     = local.backup_policy_json
#}

#resource "aws_organizations_policy_attachment" "backup_policy_to_ous" {
#  provider  = aws.mgmt
#  for_each  = toset(var.ou_ids)
#  policy_id = aws_organizations_policy.backup_policy.id
#  target_id = each.value
#}


locals {
  central_vault_arn = aws_backup_logically_air_gapped_vault.central_lag.arn


  backup_plans_config = {
    two_times = {
      name            = "Two-Times-Per-Day"
      cron_expression = "cron(0 10,22 ? * * *)"
      retention_days  = 14
      tag_value       = "two-times-per-day"
    },
    hourly = {
      name            = "Hourly-Backup-Plan"
      cron_expression = "cron(0 * * * ? *)"
      retention_days  = 2
      tag_value       = "hourly"
    },
    daily = {
      name            = "Daily-Backup-Plan"
      cron_expression = "cron(0 2 ? * * *)"
      retention_days  = 365
      tag_value       = "daily"
    },
    weekly = {
      name            = "Weekly-Backup-Plan"
      cron_expression = "cron(0 4 ? * SUN *)"
      retention_days  = 600
      tag_value       = "weekly"
    },
    monthly = {
      name            = "Monthly-Backup-Plan"
      cron_expression = "cron(0 5 1 * ? *)"
      retention_days  = 365
      tag_value       = "monthly"
    }
  }


  backup_policy_content = {
    plans = {
      for plan_key, plan_config in local.backup_plans_config :
      "${plan_key}-backup-plan" => {
        regions = { "@@assign" = ["eu-central-1"] }
        rules = {
          "${plan_key}-rule" = {
            schedule_expression            = { "@@assign" = plan_config.cron_expression }
            start_backup_window_minutes    = { "@@assign" = "60" }
            complete_backup_window_minutes = { "@@assign" = "180" }
            target_backup_vault_name       = { "@@assign" = "Default" }
            lifecycle = {
              delete_after_days = { "@@assign" = "1" }
            }
            copy_actions = {
              (local.central_vault_arn) = {
                target_backup_vault_arn = { "@@assign" = local.central_vault_arn }
                lifecycle = {
                  delete_after_days = { "@@assign" = plan_config.retention_days }
                }
              }
            }
          }
        }
        selections = {
          "resources" = {
            "TagAndTypeSelection" = {
              iam_role_arn = { "@@assign" = "arn:aws:iam::$account:role/service-role/AWSBackupDefaultServiceRole" }
              resource_types = { "@@assign" = [
                "arn:aws:ec2:*:*:volume/*", "arn:aws:ec2:*:*:instance/*", "arn:aws:rds:*:*:db:*",
                "arn:aws:dynamodb:*:*:table/*", "arn:aws:s3:::*", "arn:aws:elasticfilesystem:*:*:file-system/*"
              ] }
              conditions = {
                string_equals = {
                  "BackupTagCondition" = {
                    condition_key   = { "@@assign" = "aws:ResourceTag/Backup" }
                    condition_value = { "@@assign" = plan_config.tag_value }
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  backup_policy_json = jsonencode(local.backup_policy_content)
}

resource "aws_organizations_policy" "backup_policy" {
  provider    = aws.dyn-media
  name        = "Org-Backup-Policy-CentralCopy"
  description = "Back up tagged resources in member accounts and copy to central vault."
  type        = "BACKUP_POLICY"
  content     = local.backup_policy_json
}

resource "aws_organizations_policy_attachment" "backup_policy_to_ous" {
  provider  = aws.dyn-media
  for_each  = toset(var.ou_ids)
  policy_id = aws_organizations_policy.backup_policy.id
  target_id = each.value
}