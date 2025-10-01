terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

resource "aws_key_pair" "ssh_key" {
  key_name   = "monitoring-server-key"
  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC/sK0eMviyPn5eoFX2xWQsWR5P5nU2zT/PJpITF73Oizq2wYfn2HF9u0ydSwCRQXZeU53CQqOdVvLFs4WpgmjAF16J7zG6QQ5y1Lanc/05ZknTik1Ds5ovEoWtD56lAvRbXfo5MQAkPuyBgmFKaQ4VVQxrPCs3Fh2aSmzVPj7pHINMqyY1qrNYV5RbF+ldvunmM3SIU6nMjXvldmUk+K4KonyA5AXgvK6XL3rF9sv1Ge7RLB9aUPcT45P5wQB07GdO4hJ8M4JbMLbpHVhg+hw0+Aq/PLGQipNPiGFOmmqxm5UBQDprYPZw96OFS/jlRb1ESj6VpfZHlnnbEyzUmfbW3Aa1M1X/KrkJQeAEsQVzfBzejlzD0XXPcARREq2CatJe0kwDj5ZroqMbtmC7uwutf1BaEgpWUeXvSIOCWRHtN4tmdAAioIYWJ0vc7Lgbd4D7eXHoPxbm/2RTdlGK1aczYZfe6lghMkh22t9I6Cagn8Nl45cXn434S/WGlnoYFtfvc3nzQgHDpUllYGNCLAKrLbKvqoLK7J5aykkXZWMnzPDGpgMonNUJBeNKpepjAecr96BSV2U9aNdXsbpmCsh2fyVbtiqg887xpUf8CV3Ldjwn6k/dcqrHCWzBCQ76faV1+LfOHRFiEsVhlZpi1b5U+YPXwMuTAOYimOqup4jc4Q== codespace@codespaces-6410f9"
}

resource "aws_security_group" "monitoring_sg" {
  name        = "monitoring-sg"
  description = "Allow Grafana, Prometheus, and SSH"

  ingress {
    from_port   = 9090
    to_port     = 9090
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  ingress {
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

resource "aws_instance" "web_server" {
  ami           = "ami-005f7acd8475ac91c"
  instance_type = "t3.micro"
  vpc_security_group_ids = [aws_security_group.monitoring_sg.id]
  key_name = aws_key_pair.ssh_key.key_name
  
  user_data = <<-EOF
              #!/bin/bash
              sudo apt-get update -y
              sudo apt-get install docker.io -y
              sudo systemctl start docker
              sudo systemctl enable docker
              sudo docker network create monitoring-net
              # UPDATED: Use a specific, stable version of Prometheus
              sudo docker run --name prometheus -d --network monitoring-net -p 9090:9090 prom/prometheus:v2.45.0
              sudo docker run --name grafana -d --network monitoring-net -p 3000:3000 grafana/grafana
              EOF
}

output "public_ip" {
  value       = aws_instance.web_server.public_ip
  description = "Public IP address of our monitoring server"
}