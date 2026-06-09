terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# VPC
resource "aws_vpc" "mi_vpc" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name = "MiVPC"
  }
}

# Subred pública
resource "aws_subnet" "mi_subred" {
  vpc_id                  = aws_vpc.mi_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "MiSubredPublica"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.mi_vpc.id

  tags = {
    Name = "MiIGW"
  }
}

# Tabla de rutas
resource "aws_route_table" "rt" {
  vpc_id = aws_vpc.mi_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "MiRouteTable"
  }
}

# Asociación de la subred
resource "aws_route_table_association" "rta" {
  subnet_id      = aws_subnet.mi_subred.id
  route_table_id = aws_route_table.rt.id
}

# Security Group
resource "aws_security_group" "web_sg" {
  name   = "web-sg"
  vpc_id = aws_vpc.mi_vpc.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# EC2 con Apache instalado automáticamente
resource "aws_instance" "mi_ec2" {
  ami           = "ami-05ffe3c48a9991133"
  instance_type = "t2.micro"

  subnet_id              = aws_subnet.mi_subred.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install httpd -y
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Servidor Web desplegado con Terraform</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "ServidorWebTerraform"
  }
}

# Bucket S3
resource "aws_s3_bucket" "mi_bucket" {
  bucket = "juan-orozco-terraform-2026"

  tags = {
    Name = "MiBucketTerraform"
  }
}

output "ip_publica" {
  value = aws_instance.mi_ec2.public_ip
}