module "team_s3" {
  source = "../.."

  team_name   = "payments"
  environment = "dev"

  buckets = [
    {
      name       = "invoices"
      visibility = "private"
    }
  ]
}
