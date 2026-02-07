# ========================================
# VPC and Networking Outputs
# ========================================

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}

# ========================================
# EC2 Instance Outputs
# ========================================

output "web_server_public_ip" {
  description = "Public IP address of web_server instance"
  value       = aws_instance.web_server.public_ip
}

output "web_server_private_ip" {
  description = "Private IP address of web_server instance"
  value       = aws_instance.web_server.private_ip
}

output "app_public_ip" {
  description = "Public IP address of app instance"
  value       = aws_instance.app.public_ip
}

output "app_private_ip" {
  description = "Private IP address of app instance"
  value       = aws_instance.app.private_ip
}

# ========================================
# DNS Outputs
# ========================================

output "cloudflare_zone_id" {
  description = "Cloudflare zone ID"
  value       = data.cloudflare_zone.main.id
}

output "cloudflare_zone_name" {
  description = "Cloudflare zone name"
  value       = data.cloudflare_zone.main.name
}

output "cloudflare_name_servers" {
  description = "Cloudflare name servers for the domain"
  value       = data.cloudflare_zone.main.name_servers
}

output "route53_zone_id" {
  description = "Route53 hosted zone ID"
  value       = aws_route53_zone.subdomain.zone_id
}

output "route53_name_servers" {
  description = "Route53 name servers for the subdomain"
  value       = aws_route53_zone.subdomain.name_servers
}

output "web_server_fqdn" {
  description = "Fully qualified domain name for web_server"
  value       = aws_route53_record.web_server.fqdn
}

output "app_fqdn" {
  description = "Fully qualified domain name for app server"
  value       = aws_route53_record.app.fqdn
}

# ========================================
# Connection Information
# ========================================

output "ssh_connection_web_server" {
  description = "SSH connection command for web_server"
  value       = "ssh -i ~/.ssh/aws-eu-west-1 ubuntu@${aws_instance.web_server.public_ip}"
}

output "ssh_connection_app" {
  description = "SSH connection command for app server"
  value       = "ssh -i ~/.ssh/aws-eu-west-1 ubuntu@${aws_instance.app.public_ip}"
}

output "web_server_url" {
  description = "URL to access web_server"
  value       = "http://${aws_instance.web_server.public_ip}"
}

output "web_server_url_dns" {
  description = "URL to access web_server via DNS"
  value       = "http://${aws_route53_record.web_server.fqdn}"
}
