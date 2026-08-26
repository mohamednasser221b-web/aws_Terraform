resource "aws_lb" "nlb" {
  name               = "fastapi-nlb"
  internal           = true
  load_balancer_type = "network"
  subnets            = local.private_subnet_ids
  security_groups = [aws_security_group.nlb.id]
  # security_groups removed for maximum compatibility
}

resource "aws_lb_target_group" "fastapi_tg" {
  name        = "fastapi-tg"
  port        = var.app_port
  protocol    = "TCP"
  vpc_id      = aws_vpc.main.id
  target_type = "instance"

  health_check {
    protocol = "TCP"
    port     = var.app_port
  }
}

resource "aws_lb_target_group_attachment" "fastapi_attach" {
  target_group_arn = aws_lb_target_group.fastapi_tg.arn
  target_id        = aws_instance.fastapi_backend.id
  port             = var.app_port
}

resource "aws_lb_listener" "fastapi_listener" {
  load_balancer_arn = aws_lb.nlb.arn
  port              = var.app_port
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.fastapi_tg.arn
  }
}
