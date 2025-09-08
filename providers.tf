provider "aws" {
  alias   = "dyn-media"
  region  = var.region
  profile = var.management_account_profile
}
