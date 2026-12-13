resource "aws_secretsmanager_secret" "cart_redis" {
  name = "project-bedrock/cart-redis"

  # Delete immediately on destroy so the name is free again after a teardown/re-apply cycle.
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "cart_redis" {
  secret_id     = aws_secretsmanager_secret.cart_redis.id
  secret_string = "${aws_elasticache_cluster.cart.cache_nodes[0].address}:6379"
}
