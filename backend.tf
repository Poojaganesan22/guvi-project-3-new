terraform {
  backend "s3" {
    bucket       = "tfstate-lab-650698123924"
    key          = "project-3/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
