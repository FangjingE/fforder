# FFOrder项目启动指南

## 📦 环境要求
- Docker 20.10+
- Docker Compose 2.0+
- Java 17+
- Maven 3.6+

## 🚀 启动命令列表

### 1. 启动所有依赖服务
```bash
cd /home/fanglaozu/projects/fforder
docker compose up -d
```

### 2. 检查服务状态
```bash
# 查看所有容器状态
docker compose ps

# 查看日志
docker compose logs -f

# 检查健康状态
docker compose ps | grep -E "(healthy|unhealthy)"
```

### 3. 停止服务
```bash
# 停止但不删除容器
docker compose stop

# 停止并删除容器
docker compose down

# 停止并删除容器及数据卷（谨慎使用）
docker compose down -v
```

### 4. 启动Spring Boot应用
```bash
cd /home/fanglaozu/projects/fforder/order-service
mvn spring-boot:run
```

连接本仓库 Docker 依赖时使用 `docker` profile（API 端口 **8090**，避免与宿主机 8080 冲突，例如 RocketMQ proxy）：

```bash
mvn spring-boot:run -Dspring-boot.run.profiles=docker
```

### 5. 验证服务连通性

#### PostgreSQL验证
```bash
# 连接数据库
docker compose exec postgres psql -U postgres -d order_db

# 查询订单表
SELECT * FROM orders;
```

#### Redis验证
```bash
# Ping测试
docker compose exec redis redis-cli ping

# 连接Redis CLI
docker compose exec redis redis-cli
```

#### Kafka验证
`apache/kafka` 镜像中 CLI 位于 `/opt/kafka/bin/`（容器内监听 `localhost:9092` 为 EXTERNAL 端口）。

```bash
# 列出所有topic
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list

# 创建topic
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 \
  --create --if-not-exists --topic test.topic --partitions 1 --replication-factor 1

# 生产消息
docker compose exec kafka bash -c "echo 'test message' | /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic test.topic"

# 消费消息
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 \
  --topic test.topic --from-beginning --timeout-ms 5000
```

### 6. API测试示例

#### 创建订单
使用默认配置时为 `8080`；`docker` profile 下为 **8090**。路径为 **`/orders`**（无 `/api` 前缀）。

```bash
curl -X POST http://localhost:8090/orders \
  -H "Content-Type: application/json" \
  -d '{"userId": 1001, "productId": 101, "amount": 2999.99}'
```

#### 获取特定订单
```bash
curl http://localhost:8090/orders/1
```

### 7. 向Kafka发送测试消息

#### 向order.create发送消息
```bash
docker compose exec kafka bash -c "echo '{\"orderId\": 1, \"userId\": 1001, \"totalAmount\": 2999.99}' | /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic order.create"
```

#### 向inventory.result发送消息
```bash
docker compose exec kafka bash -c "echo '{\"orderId\": 1, \"productId\": 101, \"available\": true}' | /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic inventory.result"
```

#### 消费消息验证
```bash
# 消费order.create消息
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 \
  --topic order.create --from-beginning --timeout-ms 3000

# 消费inventory.result消息
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 \
  --topic inventory.result --from-beginning --timeout-ms 3000
```

### 8. 管理界面访问

#### Kafka UI
- 地址: http://localhost:8082
- 功能: 查看topic、消息、消费者组等

## 🔧 故障排除

### 端口冲突处理
如果遇到端口冲突，修改`docker-compose.yml`中的端口映射：

```yaml
# 修改前
ports:
  - "5432:5432"  # PostgreSQL
  - "6379:6379"  # Redis
  - "9092:9092"  # Kafka

# 修改后（示例）
ports:
  - "5433:5432"  # PostgreSQL -> 使用5433端口
  - "6380:6379"  # Redis -> 使用6380端口
  - "9093:9092"  # Kafka -> 使用9093端口
```

同时需要修改`application.yml`中的连接配置：
```yaml
spring:
  r2dbc:
    url: r2dbc:postgresql://localhost:5433/order_db  # 修改端口
  redis:
    host: localhost
    port: 6380  # 修改端口
  kafka:
    bootstrap-servers: localhost:9093  # 修改端口
```

### 订单表结构与代码不一致
若 PostgreSQL 数据卷是早期版本初始化的，可能仍存在 `order_number` / `total_amount` 等旧列，而应用实体使用 `product_id` / `amount`。应用启动会执行 `schema.sql` 中的 `CREATE TABLE IF NOT EXISTS`，**不会改写已有表**。

处理方式（开发环境，会清空订单数据）：

```bash
docker compose exec postgres psql -U postgres -d order_db \
  -c 'DROP TABLE IF EXISTS order_items CASCADE; DROP TABLE IF EXISTS orders CASCADE;'
```

然后重启 `order-service`，会按 `schema.sql` 重建 `orders` 表。或一次性重建数据卷：`docker compose down -v` 后再 `docker compose up -d`（会丢失 Postgres / Redis / Kafka 持久化数据）。

### 服务启动失败
```bash
# 查看详细日志
docker compose logs [service-name]

# 重启单个服务
docker compose restart [service-name]

# 重建服务
docker compose up -d --force-recreate [service-name]
```

### 数据持久化
数据已配置为持久化存储：
- PostgreSQL数据: `postgres_data`卷
- Redis数据: `redis_data`卷  
- Kafka数据: `kafka_data`卷

删除数据卷：
```bash
docker compose down -v
```

## 📊 服务信息汇总

| 服务 | 容器名 | 主机端口 | 内部端口 | 健康检查 |
|------|--------|----------|----------|----------|
| PostgreSQL | fforder-postgres | 5432 | 5432 | `pg_isready` |
| Redis | fforder-redis | 6379 | 6379 | `redis-cli ping` |
| Kafka | fforder-kafka | 9092 | 9092（对外）/ 29092（容器内集群） | 见 `docker-compose` healthcheck |
| Kafka UI | fforder-kafka-ui | 8082 | 8080 | - |

## 🎯 一键启动脚本
创建`start-all.sh`：
```bash
#!/bin/bash
cd /home/fanglaozu/projects/fforder
echo "启动依赖服务..."
docker compose up -d
echo "等待服务就绪..."
sleep 10
echo "启动Spring Boot应用..."
cd order-service
mvn spring-boot:run -Dspring-boot.run.profiles=docker
```