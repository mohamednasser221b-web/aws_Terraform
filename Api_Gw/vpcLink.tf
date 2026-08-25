resource "aws_apigatewayv2_vpc_link" "main" {
  name               = "fastapi-vpc-link"
  security_group_ids = [aws_security_group.vpc_link.id]
  subnet_ids         = local.private_subnet_ids
}
