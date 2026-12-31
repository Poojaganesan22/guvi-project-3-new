output "vpc_id" {
  value = aws_vpc.project-3-vpc.id
}

output "ec2_instance_id" {
  value = aws_instance.tera-ec2.id
}

output "elastic_ip" {
  value = aws_eip.tera-eip.public_ip
}

output "application_url" {
  value = "http://${aws_eip.tera-eip.public_ip}"
}

output "s3_bucket_name" {
  value = aws_s3_bucket.tera-bucket.bucket
}
