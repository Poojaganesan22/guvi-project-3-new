terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = var.aws_region
  default_tags {
    tags = { Environment = var.environment }
  }
}

variable "my_ip" {
  description = "Your public IP with /32"
  type        = string
}

# Create a VPC
resource "aws_vpc" "project-3-vpc" {
  cidr_block       = var.vpc_cidr
  instance_tenancy = "default"

  tags = {
    Name = "terra-vpc"
  }
}

# public subnet 1
resource "aws_subnet" "public-subnet-1" {
  vpc_id                  = aws_vpc.project-3-vpc.id
  cidr_block              = var.subnet_cidrs[0]
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "tera-pub-sub-1"
  }
}

# public subnet 2
resource "aws_subnet" "public-subnet-2" {
  vpc_id                  = aws_vpc.project-3-vpc.id
  cidr_block              = var.subnet_cidrs[1]
  availability_zone       = "ap-south-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "tera-pub-sub-2"
  }
}

# internet gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.project-3-vpc.id

  tags = {
    Name = "tf-igw"
  }
}

# route table and association
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.project-3-vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

resource "aws_route_table_association" "public-1" {
  subnet_id      = aws_subnet.public-subnet-1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public-2" {
  subnet_id      = aws_subnet.public-subnet-2.id
  route_table_id = aws_route_table.public.id
}

# security group
resource "aws_security_group" "tera-sg" {
  name   = "tera-sg"
  vpc_id = aws_vpc.project-3-vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "tera-sg"
  }
}

# latest Ubuntu 24.04 AMI
data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

# EC2 instance
resource "aws_instance" "tera-ec2" {
  user_data = <<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y nginx
    echo '<h1>Hello from Terraform User Data!</h1>' > /var/www/html/index.html
    systemctl enable nginx
    systemctl restart nginx
  EOF

  user_data_replace_on_change = true
  ami                         = var.ami_id != "" ? var.ami_id : data.aws_ssm_parameter.ubuntu.value
  instance_type               = var.instance_type
  iam_instance_profile        = aws_iam_instance_profile.tera-profile.name
  subnet_id                   = aws_subnet.public-subnet-1.id
  vpc_security_group_ids      = [aws_security_group.tera-sg.id]

  tags = {
    Name = "tera-ec2"
  }
}

# Elastic IP
resource "aws_eip" "tera-eip" {
  domain     = "vpc"
  instance   = aws_instance.tera-ec2.id
  depends_on = [aws_internet_gateway.igw]

  tags = {
    Name = "tera-eip"
  }
}

# S3 bucket
resource "aws_s3_bucket" "tera-bucket" {
  bucket_prefix = "tera-project-3-"

  tags = {
    Name = "tera-bucket"
  }
}

# IAM role
resource "aws_iam_role" "tera-role" {
  name = "tera-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

# S3 access for the role
resource "aws_iam_role_policy" "tera-s3-policy" {
  name = "tera-s3-policy"
  role = aws_iam_role.tera-role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.tera-bucket.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.tera-bucket.arn}/*"
      }
    ]
  })
}

# IAM role

# Instance profile
resource "aws_iam_instance_profile" "tera-profile" {
  name = "tera-instance-profile"
  role = aws_iam_role.tera-role.name
}

