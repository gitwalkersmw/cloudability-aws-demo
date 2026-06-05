# ── Common Tags ──────────────────────────────────────────────────────────────

locals {
  common_tags = {
    Environment = var.environment
    Application = var.app_name
    ManagedBy   = "terraform"
    Project     = "aws-demo"
    CostCenter  = var.cost_center != "" ? var.cost_center : "unassigned"
    Owner       = var.owner != "" ? var.owner : "unassigned"
  }

  # Resource naming prefix
  name_prefix = "${var.app_name}-${var.environment}"

  # Availability zones (use first 2 from the list)
  azs = slice(var.availability_zones, 0, 2)
}
