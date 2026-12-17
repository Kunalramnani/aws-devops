resource "aws_db_subnet_group" "this" {
  name = "${var.name}-db-subnets"
  subnet_ids = var.subnet_ids
  tags = merge(var.tags, { Name = "${var.name}-db-subnets" })
}
resource "aws_db_instance" "this" {
  identifier = "${var.name}-postgres"
  engine = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class
  allocated_storage = 20
  max_allocated_storage = 50
  storage_type = "gp3"
  storage_encrypted = true
  db_name = var.db_name
  username = var.db_username
  password = var.db_password
  db_subnet_group_name = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.security_group_id]
  publicly_accessible = false
  backup_retention_period = 1
  auto_minor_version_upgrade = true
  deletion_protection = false
  skip_final_snapshot = true
  tags = var.tags
}
