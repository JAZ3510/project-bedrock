resource "aws_elasticache_subnet_group" "cache" {
  name       = "bedrock-cache-subnets"
  subnet_ids = aws_subnet.private[*].id
}

resource "aws_security_group" "cache" {
  name        = "bedrock-cache-sg"
  description = "Redis from inside the VPC only"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "bedrock-cache-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "cache_redis" {
  security_group_id = aws_security_group.cache.id
  description       = "Redis from the VPC"
  ip_protocol       = "tcp"
  from_port         = 6379
  to_port           = 6379
  cidr_ipv4         = "10.0.0.0/16"
}

# One node, no transit encryption (the cart service speaks plain Redis).
# Do NOT set `port`: AWS defaults to 6379 and the emulator picks a random port,
# so setting it would show a perpetual diff in the emulator re-plan.
resource "aws_elasticache_cluster" "cart" {
  cluster_id           = "bedrock-cart-redis"
  engine               = "redis"
  engine_version       = "7.1"
  node_type            = "cache.t4g.micro"
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
  subnet_group_name    = aws_elasticache_subnet_group.cache.name
  security_group_ids   = [aws_security_group.cache.id]
}
