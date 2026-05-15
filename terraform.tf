terraform {
  # Define os plugins necessários para a execução do projeto
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      # Pinning: Permite atualizações incrementais (Minor/Patch), bloqueia mudanças de versão Major
      version = "~> 5.92"
    }
  }

  # Versão mínima do binário do Terraform CLI instalada no SO (WSL/Linux)
  required_version = ">= 1.2"
}
