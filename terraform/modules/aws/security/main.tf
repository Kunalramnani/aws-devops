resource "aws_security_group" "jenkins" {
  name = "${var.name}-jenkins-sg"
  description = "Jenkins access restricted to administrator CIDR"
  vpc_id = var.vpc_id
  ingress {
    description = "Jenkins UI"
    from_port = 8080
    to_port = 8080
    protocol = "tcp"
    cidr_blocks = [var.admin_cidr]
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = merge(var.tags, { Name = "${var.name}-jenkins-sg" })
}
resource "aws_security_group" "rds" {
  name = "${var.name}-rds-sg"
  description = "PostgreSQL access from explicitly approved client CIDRs"
  vpc_id = var.vpc_id
  dynamic "ingress" {
    for_each = var.rds_client_cidrs
    content {
      description = "PostgreSQL approved private client"
      from_port = 5432
      to_port = 5432
      protocol = "tcp"
      cidr_blocks = [ingress.value]
    }
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = merge(var.tags, { Name = "${var.name}-rds-sg" })
}
