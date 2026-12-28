output "public_ip" {
  value = aws_instance.mssql_vm.public_ip
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/${aws_key_pair.fde_key.key_name}.pem ubuntu@${aws_instance.mssql_vm.public_ip}"
}

output "private_key_pem" {
  value     = tls_private_key.ec2_key.private_key_pem
  sensitive = true
}
