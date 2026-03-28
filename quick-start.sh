#!/bin/bash

echo "🚀 快速启动FFOrder项目..."

# 检查Docker
if ! docker info > /dev/null 2>&1; then
    echo "❌ Docker服务未运行"
    echo "请先启动: sudo service docker start"
    exit 1
fi

echo "📦 启动依赖服务..."
docker compose up -d

echo "⏳ 等待服务启动..."
sleep 15

echo "🔧 创建Kafka主题..."
docker exec order-kafka kafka-topics --bootstrap-server localhost:9092 --create --topic order-created --partitions 3 --replication-factor 1 2>/dev/null || true
docker exec order-kafka kafka-topics --bootstrap-server localhost:9092 --create --topic inventory-request --partitions 3 --replication-factor 1 2>/dev/null || true
docker exec order-kafka kafka-topics --bootstrap-server localhost:9092 --create --topic inventory-result --partitions 3 --replication-factor 1 2>/dev/null || true

echo "✅ 服务已就绪!"
echo ""
echo "📊 服务状态:"
echo "  PostgreSQL: localhost:5432"
echo "  Redis: localhost:6379"
echo "  Kafka: localhost:9092"
echo ""
echo "🖥️  管理界面:"
echo "  Kafka UI: http://localhost:8081"
echo "  Redis Commander: http://localhost:8082"
echo "  pgAdmin: http://localhost:8083 (admin@example.com/admin)"
echo ""
echo "🎯 下一步:"
echo "  1. 进入order-service目录: cd order-service"
echo "  2. 启动应用: mvn spring-boot:run -Dspring-boot.run.profiles=docker"
echo "  3. 或者使用IDE启动项目"
echo ""
echo "📝 测试API:"
echo "  GET http://localhost:8080/api/orders"
echo "  POST http://localhost:8080/api/orders"