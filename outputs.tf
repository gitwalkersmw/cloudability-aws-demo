# ── Network Outputs ───────────────────────────────────────────────────────────

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = aws_subnet.private[*].id
}

output "database_subnet_ids" {
  description = "IDs of database subnets"
  value       = aws_subnet.database[*].id
}

# ── Load Balancer Outputs ─────────────────────────────────────────────────────

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = aws_lb.main.zone_id
}

output "alb_url" {
  description = "URL of the Application Load Balancer"
  value       = "http://${aws_lb.main.dns_name}"
}

# ── Database Outputs ──────────────────────────────────────────────────────────

output "rds_endpoint" {
  description = "RDS MySQL endpoint"
  value       = aws_db_instance.main.endpoint
}

output "rds_address" {
  description = "RDS MySQL address (hostname)"
  value       = aws_db_instance.main.address
}

output "rds_port" {
  description = "RDS MySQL port"
  value       = aws_db_instance.main.port
}

output "rds_database_name" {
  description = "Name of the MySQL database"
  value       = aws_db_instance.main.db_name
}

# ── Auto Scaling Outputs ──────────────────────────────────────────────────────

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.app.name
}

output "autoscaling_group_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.app.arn
}

output "launch_template_id" {
  description = "ID of the Launch Template"
  value       = aws_launch_template.app.id
}

# ── IAM Outputs ───────────────────────────────────────────────────────────────

output "ec2_instance_profile_name" {
  description = "Name of the EC2 instance profile"
  value       = aws_iam_instance_profile.ec2.name
}

output "ec2_role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = aws_iam_role.ec2.arn
}

# ── Security Group Outputs ────────────────────────────────────────────────────

output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = aws_security_group.alb.id
}

output "ec2_security_group_id" {
  description = "ID of the EC2 security group"
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID of the RDS security group"
  value       = aws_security_group.rds.id
}

# ── Parameter Store Outputs ───────────────────────────────────────────────────

output "parameter_store_prefix" {
  description = "Prefix for Parameter Store parameters"
  value       = "/${local.name_prefix}/"
}

# ── Application Information ───────────────────────────────────────────────────

output "application_url" {
  description = "URL to access the application"
  value       = "http://${aws_lb.main.dns_name}"
}

output "health_check_url" {
  description = "URL for health check endpoint"
  value       = "http://${aws_lb.main.dns_name}/health"
}

# ── Deployment Information ────────────────────────────────────────────────────

output "deployment_info" {
  description = "Deployment information and next steps"
  value = {
    environment    = var.environment
    region         = var.aws_region
    app_name       = var.app_name
    instance_type  = var.ec2_instance_type
    db_instance    = var.db_instance_class
    min_instances  = var.asg_min_size
    max_instances  = var.asg_max_size
    multi_az_db    = var.db_multi_az
  }
}

# ── Cost Tracking ─────────────────────────────────────────────────────────────

output "cost_tags" {
  description = "Tags applied to all resources for cost tracking"
  value       = local.common_tags
}
