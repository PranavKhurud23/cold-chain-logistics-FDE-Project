data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_ssm_parameter" "ubuntu_2404" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "tls_private_key" "ec2_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "fde_key" {
  key_name   = "${var.project_name}-key"
  public_key = tls_private_key.ec2_key.public_key_openssh
}

resource "aws_security_group" "cold_chain_sg" {
  name        = "${var.project_name}-sg"
  description = "SSH, SQL Server, and Streamlit access for cold-chain FDE"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH from dev IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  ingress {
    description = "SQL Server from dev IP"
    from_port   = 1433
    to_port     = 1433
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  ingress {
    description = "Streamlit UI"
    from_port   = 8501
    to_port     = 8501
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

resource "aws_instance" "mssql_vm" {
  ami                    = data.aws_ssm_parameter.ubuntu_2404.value
  instance_type          = var.instance_type
  subnet_id              = data.aws_subnets.default.ids[0]
  key_name               = aws_key_pair.fde_key.key_name
  vpc_security_group_ids = [aws_security_group.cold_chain_sg.id]

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail
    apt-get update -y
    apt-get install -y docker.io
    systemctl enable --now docker
    usermod -aG docker ubuntu

    docker volume create mssql_data
    docker run -d \
      --name legacy-mssql \
      --restart unless-stopped \
      -v mssql_data:/var/opt/mssql \
      -e "ACCEPT_EULA=Y" \
      -e "MSSQL_SA_PASSWORD=${var.mssql_sa_password}" \
      -p 1433:1433 \
      mcr.microsoft.com/mssql/server:2022-latest
  EOF

  tags = {
    Name    = "${var.project_name}-mssql"
    Project = "cold-chain-logistics-FDE"
  }
}
