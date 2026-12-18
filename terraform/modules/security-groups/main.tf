# Public EC2 SG: chỉ SSH (22) từ 1 IP cụ thể
resource "aws_security_group" "public" {
  name        = "${var.name}-public-ec2-sg"
  description = "Public EC2: SSH tu IP cu the"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH tu IP cua nguoi dung"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_ssh_cidrs
  }

  egress {
    description = "Cho phep ra ngoai"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.name}-public-ec2-sg" })
}

# Private EC2 SG: chỉ nhận SSH (và ICMP để test ping) từ Public EC2 SG
resource "aws_security_group" "private" {
  name        = "${var.name}-private-ec2-sg"
  description = "Private EC2: chi nhan tu Public EC2"
  vpc_id      = var.vpc_id

  ingress {
    description     = "SSH tu Public EC2"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.public.id]
  }

  ingress {
    description     = "ICMP (ping) tu Public EC2"
    from_port       = -1
    to_port         = -1
    protocol        = "icmp"
    security_groups = [aws_security_group.public.id]
  }

  egress {
    description = "Cho phep ra ngoai (qua NAT)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.name}-private-ec2-sg" })
}
