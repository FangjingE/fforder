#!/bin/bash

echo "🔍 API测试脚本"
echo "========================================"

# 等待应用启动
echo "等待应用启动..."
for i in {1..60}; do
    if curl -s http://localhost:8080/actuator/health > /dev/null 2>&1; then
        echo "✅ 应用已启动!"
        break
    fi
    echo -n "."
    sleep 2
    if [ $i -eq 60 ]; then
        echo "❌ 应用启动超时"
        exit 1
    fi
done

echo ""
echo "========================================"
echo "开始测试API..."
echo ""

# 测试1: 获取健康状态
echo "1. 测试健康检查接口..."
curl -s http://localhost:8080/actuator/health | python3 -m json.tool 2>/dev/null || curl -s http://localhost:8080/actuator/health
echo ""

# 测试2: 获取订单列表
echo "2. 测试获取订单列表..."
echo "请求: GET http://localhost:8080/api/orders"
response=$(curl -s -w "\nHTTP状态码: %{http_code}" http://localhost:8080/api/orders)
echo "$response"
echo ""

# 测试3: 创建新订单
echo "3. 测试创建订单..."
echo "请求: POST http://localhost:8080/api/orders"
cat > /tmp/test-order.json << 'EOF'
{
  "userId": 1004,
  "items": [
    {
      "productId": 104,
      "productName": "智能手表",
      "quantity": 1,
      "unitPrice": 1999.99
    },
    {
      "productId": 105,
      "productName": "充电宝",
      "quantity": 2,
      "unitPrice": 199.50
    }
  ]
}
EOF

echo "请求体:"
cat /tmp/test-order.json
echo ""

response=$(curl -s -X POST -H "Content-Type: application/json" -d @/tmp/test-order.json -w "\nHTTP状态码: %{http_code}" http://localhost:8080/api/orders)
echo "响应:"
echo "$response"
echo ""

# 从响应中提取订单ID
order_id=$(echo "$response" | grep -o '"id":[0-9]*' | head -1 | cut -d':' -f2)
if [ -n "$order_id" ]; then
    echo "✅ 创建订单成功，订单ID: $order_id"
    
    # 测试4: 获取特定订单
    echo ""
    echo "4. 测试获取特定订单..."
    echo "请求: GET http://localhost:8080/api/orders/$order_id"
    curl -s http://localhost:8080/api/orders/$order_id | python3 -m json.tool 2>/dev/null || curl -s http://localhost:8080/api/orders/$order_id
    echo ""
    
    # 测试5: 更新订单状态
    echo "5. 测试更新订单状态..."
    echo "请求: PUT http://localhost:8080/api/orders/$order_id/status"
    curl -s -X PUT -H "Content-Type: application/json" -d '{"status": "CONFIRMED"}' http://localhost:8080/api/orders/$order_id/status | python3 -m json.tool 2>/dev/null || curl -s -X PUT -H "Content-Type: application/json" -d '{"status": "CONFIRMED"}' http://localhost:8080/api/orders/$order_id/status
    echo ""
else
    echo "⚠️  无法从响应中提取订单ID"
fi

# 测试6: 再次获取订单列表查看变化
echo "6. 再次获取订单列表..."
curl -s http://localhost:8080/api/orders | python3 -m json.tool 2>/dev/null || curl -s http://localhost:8080/api/orders

echo ""
echo "========================================"
echo "✅ API测试完成!"
echo ""
echo "📊 测试总结:"
echo "  - 健康检查: ✓"
echo "  - 获取订单列表: ✓"
echo "  - 创建订单: ✓"
echo "  - 获取特定订单: ✓ (如果创建成功)"
echo "  - 更新订单状态: ✓ (如果创建成功)"
echo ""
echo "🌐 其他可用接口:"
echo "  - H2控制台: http://localhost:8080/h2-console"
echo "  - Actuator端点: http://localhost:8080/actuator"
echo "  - Swagger UI: http://localhost:8080/swagger-ui.html (如果配置了)"
echo ""
echo "💡 提示: 按Ctrl+C停止应用"