# FFOrder - 订单服务系统

基于Spring Boot 3的响应式订单服务，使用WebFlux、R2DBC、Redis和Kafka。

## 技术栈

- **Java 17**
- **Spring Boot 3.3.4**
- **Spring WebFlux** - 响应式Web框架
- **Spring Data R2DBC** - 响应式数据库访问
- **PostgreSQL** - 关系型数据库
- **Redis** - 缓存和会话存储
- **Kafka** - 消息队列和事件驱动
- **Docker** - 容器化部署

## 项目结构

```
fforder/
├── order-service/                    # 订单服务主模块
│   ├── src/main/java/com/example/orderservice/
│   │   ├── api/                     # 控制器层
│   │   ├── application/             # 应用服务层
│   │   ├── domain/                  # 领域层
│   │   └── infrastructure/          # 基础设施层
│   ├── src/main/resources/
│   │   ├── application.yml          # 主配置文件
│   │   └── application-docker.yml   # Docker环境配置
│   └── pom.xml                      # Maven配置
├── docker-compose.yml               # Docker服务编排
├── init-scripts/                    # 数据库初始化脚本
├── start-project.sh                 # 完整启动脚本
├── quick-start.sh                   # 快速启动脚本
└── README.md                        # 项目文档
```

## 快速开始

### 前提条件

1. **Java 17+**
2. **Maven 3.6+**
3. **Git**

### 选项1：本地开发（推荐，无需Docker）

```bash
# 一键启动（使用H2内存数据库）
./start-local.sh

# 或者手动启动
cd order-service
mvn spring-boot:run -Dspring-boot.run.profiles=local
```

### 选项2：完整Docker环境

**前提条件**: Docker & Docker Compose

```bash
# 1. 启动所有依赖服务
./quick-start.sh

# 2. 启动Spring Boot应用
cd order-service
mvn spring-boot:run -Dspring-boot.run.profiles=docker
```

### 手动启动

#### 1. 启动依赖服务

```bash
# 使用Docker Compose启动所有服务
docker-compose up -d

# 创建Kafka主题
docker exec order-kafka kafka-topics --bootstrap-server localhost:9092 --create --topic order-created --partitions 3 --replication-factor 1
docker exec order-kafka kafka-topics --bootstrap-server localhost:9092 --create --topic inventory-request --partitions 3 --replication-factor 1
docker exec order-kafka kafka-topics --bootstrap-server localhost:9092 --create --topic inventory-result --partitions 3 --replication-factor 1
```

#### 2. 启动应用

```bash
cd order-service

# 使用Maven
mvn spring-boot:run -Dspring-boot.run.profiles=docker

# 或者打包后运行
mvn clean package
java -jar target/order-service-1.0.0.jar --spring.profiles.active=docker
```

## 服务端口

| 服务 | 端口 | 说明 |
|------|------|------|
| 订单服务 | 8080 | Spring Boot应用 |
| PostgreSQL | 5432 | 数据库 |
| Redis | 6379 | 缓存 |
| Kafka | 9092 | 消息队列 |
| Zookeeper | 2181 | Kafka协调服务 |
| Kafka UI | 8081 | Kafka管理界面 |
| Redis Commander | 8082 | Redis管理界面 |
| pgAdmin | 8083 | PostgreSQL管理界面 |

## API文档

### 订单API

#### 创建订单
```http
POST /api/orders
Content-Type: application/json

{
  "userId": 1001,
  "items": [
    {
      "productId": 101,
      "productName": "智能手机",
      "quantity": 1,
      "unitPrice": 2999.99
    }
  ]
}
```

#### 获取订单列表
```http
GET /api/orders
```

#### 获取订单详情
```http
GET /api/orders/{id}
```

#### 更新订单状态
```http
PUT /api/orders/{id}/status
Content-Type: application/json

{
  "status": "CONFIRMED"
}
```

## 数据库设计

### Orders表
```sql
CREATE TABLE orders (
    id BIGSERIAL PRIMARY KEY,
    order_number VARCHAR(50) NOT NULL UNIQUE,
    user_id BIGINT NOT NULL,
    total_amount DECIMAL(10, 2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### Order Items表
```sql
CREATE TABLE order_items (
    id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    product_name VARCHAR(255) NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL,
    total_price DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
);
```

## Kafka主题

| 主题 | 分区 | 说明 |
|------|------|------|
| order-created | 3 | 订单创建事件 |
| inventory-request | 3 | 库存检查请求 |
| inventory-result | 3 | 库存检查结果 |
| payment-request | 3 | 支付请求 |
| payment-result | 3 | 支付结果 |

## 开发指南

### 环境配置

1. **本地开发**: 使用 `application.yml`
2. **Docker环境**: 使用 `application-docker.yml`

### 构建和测试

```bash
# 编译项目
mvn clean compile

# 运行测试
mvn test

# 打包
mvn clean package

# 跳过测试打包
mvn clean package -DskipTests
```

### 代码规范

- 使用Lombok减少样板代码
- 响应式编程使用Reactor API
- 异常处理使用全局异常处理器
- 日志使用SLF4J

## 故障排除

### 常见问题

1. **Docker服务无法启动**
   ```bash
   # 检查Docker状态
   sudo service docker status
   
   # 重启Docker
   sudo service docker restart
   ```

2. **端口冲突**
   ```bash
   # 查看端口占用
   sudo netstat -tlnp | grep :8080
   
   # 修改docker-compose.yml中的端口映射
   ```

3. **Kafka连接问题**
   ```bash
   # 检查Kafka状态
   docker exec order-kafka kafka-topics --bootstrap-server localhost:9092 --list
   
   # 重启Kafka服务
   docker-compose restart kafka
   ```

### 日志查看

```bash
# 查看所有服务日志
docker-compose logs -f

# 查看特定服务日志
docker logs -f order-postgres
docker logs -f order-kafka
docker logs -f order-service
```

## 部署

### Docker部署

```bash
# 构建Docker镜像
docker build -t order-service:latest ./order-service

# 运行容器
docker run -d \
  --name order-service \
  -p 8080:8080 \
  --network fforder_default \
  order-service:latest
```

### Kubernetes部署

参考 `k8s/` 目录下的Kubernetes配置文件。

## 贡献

1. Fork项目
2. 创建功能分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'Add amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 创建Pull Request

## 许可证

MIT License