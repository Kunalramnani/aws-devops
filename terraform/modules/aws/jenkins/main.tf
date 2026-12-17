
resource "aws_iam_role" "this" {
  name = "${var.name}-jenkins-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "ecr" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  name = "${var.name}-jenkins-profile"
  role = aws_iam_role.this.name
}

resource "aws_instance" "this" {
  ami                         = var.jenkins_ami_id
  instance_type               = var.instance_type
  #subnet_id                   = var.subnet_id
  #vpc_security_group_ids      = [var.security_group_id]
  iam_instance_profile        = aws_iam_instance_profile.this.name
  associate_public_ip_address = true

  metadata_options {
    http_tokens = "required"
  }

  user_data = <<-USERDATA
    #!/bin/bash
    set -euxo pipefail

    dnf update -y
    dnf install -y java-17-amazon-corretto docker git wget maven awscli-2 curl

    systemctl enable --now docker
    usermod -aG docker ec2-user

    wget -O /etc/yum.repos.d/jenkins.repo \
      https://pkg.jenkins.io/redhat-stable/jenkins.repo

    rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key

    dnf install -y jenkins

    usermod -aG docker jenkins
    systemctl enable --now jenkins

    curl -fsSL \
      -o /usr/local/bin/kubectl \
      https://dl.k8s.io/release/v${var.kubectl_version}/bin/linux/amd64/kubectl

    chmod +x /usr/local/bin/kubectl

    systemctl restart jenkins
  USERDATA

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
    encrypted   = true
  }

  tags = merge(var.tags, {
    Name = "${var.name}-jenkins"
  })
}
