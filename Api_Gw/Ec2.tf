# ------------------------------------------------------------------
# AMI
# ------------------------------------------------------------------
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# ------------------------------------------------------------------
# SSH Key
# ------------------------------------------------------------------
resource "tls_private_key" "this" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "this" {
  key_name   = "fastapi-backend-key"
  public_key = tls_private_key.this.public_key_openssh
}

resource "local_file" "private_key" {
  content         = tls_private_key.this.private_key_pem
  filename        = "${path.module}/fastapi-backend-key.pem"
  file_permission = "0400"
}

# ------------------------------------------------------------------
# User Data
# ------------------------------------------------------------------
locals {
  user_data = <<-EOF
    #!/bin/bash
    dnf install -y python3-pip
    pip3 install fastapi uvicorn --target /opt/app/deps

    mkdir -p /opt/app
    cat > /opt/app/app.py << 'PYEOF'
    from fastapi import FastAPI

    app = FastAPI()

    @app.get("/items/{item_id}")
    def read_item(item_id: int, q: str = None):
        return {"item_id": item_id, "q": q}

    @app.get("/health")
    def health():
        return {"status": "ok"}
    PYEOF

    # Fix permissions so ec2-user can read (even though we run as root)
    chmod -R 755 /opt/app

    cat > /etc/systemd/system/fastapi.service << 'SVCEOF'
    [Unit]
    Description=FastAPI app
    After=network.target

    [Service]
    WorkingDirectory=/opt/app
    Environment="PYTHONPATH=/opt/app/deps"
    ExecStart=/usr/bin/python3 -m uvicorn app:app --host 0.0.0.0 --port ${var.app_port}
    Restart=always

    [Install]
    WantedBy=multi-user.target
    SVCEOF

    systemctl daemon-reload
    systemctl enable fastapi
    systemctl start fastapi
  EOF
}
# ------------------------------------------------------------------
# EC2 Instance — PRIVATE, no public IP
# ------------------------------------------------------------------
resource "aws_instance" "fastapi_backend" {
  ami           = data.aws_ami.al2023.id
  instance_type = var.instance_type
  key_name      = aws_key_pair.this.key_name

  # CRITICAL: place in private subnet, no public IP
  subnet_id                   = aws_subnet.private_a.id
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.ec2_private.id]

  user_data = local.user_data

  tags = {
    Name = "fastapi-backend"
  }
}
