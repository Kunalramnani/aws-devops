output "instance_id" { value = aws_instance.this.id }
output "public_ip" { value = aws_instance.this.public_ip }
output "iam_role_name" { value = aws_iam_role.this.name }

output "instance_role_arn" { value = aws_iam_role.this.arn }

output "instance_role_name" { value = aws_iam_role.this.name }
