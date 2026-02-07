# ========================================
# Cloudflare Domain (використовуємо існуючий)
# ========================================

data "cloudflare_zone" "main" {
  name = var.domain_name
}

# ========================================
# VPC and Networking
# ========================================

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "main-vpc"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main-igw"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "public-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# ========================================
# Security Groups
# ========================================

# Security group for web_server
resource "aws_security_group" "web_server" {
  name        = "web-server-sg"
  description = "Security group for web server - allows HTTP, HTTPS, and SSH"
  vpc_id      = aws_vpc.main.id

  # HTTP access from anywhere
  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS access from anywhere
  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH access
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "web-server-sg"
  }
}

# Security group for app server
resource "aws_security_group" "app" {
  name        = "app-server-sg"
  description = "Security group for app server - allows port 8080 from web_server and SSH"
  vpc_id      = aws_vpc.main.id

  # Port 8080 from web_server only
  ingress {
    description     = "Port 8080 from web_server"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.web_server.id]
  }

  # SSH access
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "app-server-sg"
  }
}

# ========================================
# SSH Key Pair
# ========================================

resource "aws_key_pair" "deployer" {
  key_name   = "deployer-key"
  public_key = var.ssh_public_key

  tags = {
    Name = "deployer-key"
  }
}

# ========================================
# EC2 Instances
# ========================================

resource "aws_instance" "web_server" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web_server.id]
  key_name               = aws_key_pair.deployer.key_name

  tags = {
    Name = "web_server"
  }

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y nginx
              systemctl start nginx
              systemctl enable nginx
              echo "<h1>Web Server - $(hostname)</h1>" > /var/www/html/index.html
              EOF
}

resource "aws_instance" "app" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.app.id]
  key_name               = aws_key_pair.deployer.key_name

  tags = {
    Name = "app"
  }

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y python3 python3-pip
              mkdir -p /opt/app
              cat > /opt/app/server.py <<'PYTHON'
              from http.server import HTTPServer, BaseHTTPRequestHandler

              class SimpleHandler(BaseHTTPRequestHandler):
                  def do_GET(self):
                      self.send_response(200)
                      self.send_header('Content-type', 'text/html')
                      self.end_headers()
                      self.wfile.write(b'<h1>App Server - Running on port 8080</h1>')

              httpd = HTTPServer(('0.0.0.0', 8080), SimpleHandler)
              print('Server running on port 8080...')
              httpd.serve_forever()
              PYTHON

              cat > /etc/systemd/system/app.service <<'SERVICE'
              [Unit]
              Description=Simple App Server
              After=network.target

              [Service]
              Type=simple
              User=ubuntu
              WorkingDirectory=/opt/app
              ExecStart=/usr/bin/python3 /opt/app/server.py
              Restart=always

              [Install]
              WantedBy=multi-user.target
              SERVICE

              systemctl daemon-reload
              systemctl start app
              systemctl enable app
              EOF
}

# ========================================
# Route53 Hosted Zone
# ========================================

resource "aws_route53_zone" "subdomain" {
  name = "${var.subdomain}.${var.domain_name}"

  tags = {
    Name = "subdomain-hosted-zone"
  }
}

# ========================================
# Route53 DNS Records
# ========================================

resource "aws_route53_record" "web_server" {
  zone_id = aws_route53_zone.subdomain.zone_id
  name    = "web.${var.subdomain}.${var.domain_name}"
  type    = "A"
  ttl     = 300
  records = [aws_instance.web_server.public_ip]
}

resource "aws_route53_record" "app" {
  zone_id = aws_route53_zone.subdomain.zone_id
  name    = "app.${var.subdomain}.${var.domain_name}"
  type    = "A"
  ttl     = 300
  records = [aws_instance.app.public_ip]
}

# ========================================
# Cloudflare NS Records
# ========================================

# AWS Route53 завжди повертає рівно 4 name servers
resource "cloudflare_record" "subdomain_ns" {
  count = 4

  zone_id = data.cloudflare_zone.main.id
  name    = var.subdomain
  content = aws_route53_zone.subdomain.name_servers[count.index]
  type    = "NS"
  ttl     = 3600
}
