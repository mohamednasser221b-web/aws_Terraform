# -----------------------------------------------------------------------------
# HTTP API (v2) — NOT a REST API (v1)
# -----------------------------------------------------------------------------
resource "aws_apigatewayv2_api" "Moriarty_Api" {
  name          = "Moriarty_Api"
  protocol_type = "HTTP"
  description   = "Studying the API Gateway for Moriarty project"
}

# -----------------------------------------------------------------------------
# Integration: VPC Link → NLB
# -----------------------------------------------------------------------------
resource "aws_apigatewayv2_integration" "ec2_proxy" {
  api_id             = aws_apigatewayv2_api.Moriarty_Api.id
  integration_type   = "HTTP_PROXY"
  integration_method = "ANY"

  # NLB DNS + greedy path variable
  integration_uri = "http://${aws_lb.nlb.dns_name}:${var.app_port}/{proxy}"

  # Enter the VPC through the VPC Link
  connection_type = "VPC_LINK"
  connection_id   = aws_apigatewayv2_vpc_link.main.id
}

# -----------------------------------------------------------------------------
# Route: catch-all
# -----------------------------------------------------------------------------
resource "aws_apigatewayv2_route" "proxy_route" {
  api_id    = aws_apigatewayv2_api.Moriarty_Api.id
  route_key = "ANY /{proxy+}"
  target    = "integrations/${aws_apigatewayv2_integration.ec2_proxy.id}"
}

# -----------------------------------------------------------------------------
# Stage: $default with auto-deploy
# -----------------------------------------------------------------------------
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.Moriarty_Api.id
  name        = "$default"
  auto_deploy = true
}
