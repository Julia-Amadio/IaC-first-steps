provider "aws" {
  region  = "us-east-1"
  # Utiliza o profile configurado via 'aws configure' no ambiente local
  profile = "default"
}

# Realiza uma query na API da AWS para localizar o ID da Amazon Machine Image (AMI)
data "aws_ami" "ubuntu" {
  most_recent = true
  filter {
    name   = "name"
    # Filtro por string prefixada
    # O wildcard '*' captura builds recentes com patches de segurança
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
  # ID da conta AWS da Canonical (distribuidora oficial do Ubuntu)
  owners = ["099720109477"]
}

# --- GESTÃO DE IDENTIDADE E ACESSO (IAM) ---

# 1. Define uma IAM Role para permitir que serviços AWS assumam esta identidade
resource "aws_iam_role" "ec2_ssm_role" {
  name = "julia_ec2_ssm_role"

  # Trust Policy: Permite especificamente que o serviço EC2 utilize esta Role (AssumeRole)
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

# 2. Associa uma Managed Policy da AWS à Role criada (Policy Attachment)
resource "aws_iam_role_policy_attachment" "ssm_policy" {
  role       = aws_iam_role.ec2_ssm_role.name
  # ARN da política que concede permissões de comunicação com o AWS Systems Manager
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# 3. Encapsula a Role em um perfil de instância para vinculação direta com hardware virtual (EC2)
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "julia_ec2_ssm_profile"
  role = aws_iam_role.ec2_ssm_role.name
}

# --- FIREWALL (SECURITY GROUP) ---

resource "aws_security_group" "sg_ssm" {
  name        = "sg_estudos_ssm"
  description = "Regras de tráfego para instância gerenciada via SSM"

  # Regra de Ingress (ENTRADA): permite tráfego na porta do servidor web (Busybox)
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Regra de Egress (SAÍDA): permite que a instância inicie conexões externas (necessário para Agent SSM)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # Curinga para todos os protocolos (TCP, UDP, ICMP)
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- RECURSOS DE COMPUTE ---

resource "aws_instance" "app_server" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"
  
  # Associa a identidade IAM à instância para permitir acesso via Session Manager (SSM)
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name

  # Associa o firewall virtual definido anteriormente
  vpc_security_group_ids = [aws_security_group.sg_ssm.id]

  tags = {
    Name = "learn-terraform"
  }
}
