output "broken" {
  value = aws_instance.does_not_exist.id
}
