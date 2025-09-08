variable "region" {
  type    = string
  default = "eu-central-1"
}

variable "organization_id" {
  default = "o-ppkzjmywn4"
}

variable "management_account_profile" {
  description = "AWS CLI profile for management/central account"
  type        = string
}

variable "central_account_id" {
  default = "660571558619"
}

variable "ou_ids" {
  type    = list(string)
  default = ["ou-c7dt-bn8vj0b5", "ou-c7dt-398jbgv3"]
}

variable "central_backup_vault_name" {
  default = "central-lag-vault"
}

variable "enable_vault_lock" {
  default = true
}
