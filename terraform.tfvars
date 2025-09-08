# Region for all operations
region = "eu-central-1"

# Your AWS Organization ID
organization_id = "o-zh0iuh87kj"

# The profile name that assumes AdminRoleForTerraform (from ~/.aws/config)
management_account_profile = "dyn-media"

# Central == Management account in your setup
central_account_id = "515645413120"

# OU IDs to receive the AWS Backup Policy
ou_ids = [
  "ou-c7dt-bn8vj0b5",
  "ou-c7dt-398jbgv3",
]

# Central vault config
central_backup_vault_name = "central-lag-vault"
enable_vault_lock         = true
