#!/bin/bash

echo "🚀 启动FFOrder项目（本地模式）"
echo "========================================"

# 检查Java版本
echo "检查Java版本..."
java_version=$(java -version 2>&1 | head -1 | cut -d'"' -f2)
if [[ $java_version == 17* ]]; then
    echo "✅ Java版本: $java_version"
else
    echo "⚠️  当前Java版本: $java_version"
    echo "建议使用Java 17"
fi

# 检查Maven
echo -n "检查Maven..."
if command -v mvn &> /dev/null; then
    echo " ✅"
else
    echo " ❌"
    echo "错误: Maven未安装"
    echo "请安装Maven: sudo apt install maven"
    exit 1
fi

# 进入项目目录
cd order-service || exit 1

echo ""
echo "📦 项目信息:"
echo "  - 项目: order-service"
echo "  - Spring Boot: 3.3.4"
echo "  - 数据库: PostgreSQL (R2DBC)"
echo "  - 缓存: Redis (Reactive)"
echo "  - 事件: Kafka (Reactive)"
echo ""
echo "🔧 配置:"
echo "  - 使用 application.yml"
echo "  - 需要准备: PostgreSQL / Redis / Kafka"
echo ""
echo "🌐 访问地址:"
echo "  - 应用: http://localhost:8080"
echo ""
echo "📋 API端点:"
echo "  - GET  /orders/{id}          - 获取订单详情"
echo "  - POST /orders               - 创建订单"
echo ""
echo "========================================"
echo "开始构建并启动应用..."
echo ""

# 构建并启动应用
mvn org.springframework.boot:spring-boot-maven-plugin:3.3.4:run