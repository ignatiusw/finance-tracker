terraform {
  required_version = "1.17.3"

  cloud {
    
    organization = "iggy-personal"

    workspaces {
      name = "finance-tracker"
    }
  }
}