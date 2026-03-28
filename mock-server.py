#!/usr/bin/env python3
"""
简单的Mock服务器，模拟FFOrder API
用于在Spring Boot应用启动前测试API设计
"""

from http.server import HTTPServer, BaseHTTPRequestHandler
import json
import time

# 模拟数据
mock_orders = [
    {
        "id": 1,
        "orderNumber": "ORD-20240327-001",
        "userId": 1001,
        "totalAmount": 2999.99,
        "status": "PENDING",
        "createdAt": "2024-03-27T10:00:00Z",
        "items": [
            {
                "id": 1,
                "productId": 101,
                "productName": "智能手机",
                "quantity": 1,
                "unitPrice": 2999.99,
                "totalPrice": 2999.99
            }
        ]
    },
    {
        "id": 2,
        "orderNumber": "ORD-20240327-002",
        "userId": 1002,
        "totalAmount": 1599.50,
        "status": "CONFIRMED",
        "createdAt": "2024-03-27T11:00:00Z",
        "items": [
            {
                "id": 2,
                "productId": 102,
                "productName": "笔记本电脑",
                "quantity": 1,
                "unitPrice": 1599.50,
                "totalPrice": 1599.50
            }
        ]
    }
]

next_order_id = 3

class OrderHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/api/orders':
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps(mock_orders).encode())
        
        elif self.path.startswith('/api/orders/'):
            try:
                order_id = int(self.path.split('/')[-1])
                order = next((o for o in mock_orders if o['id'] == order_id), None)
                
                if order:
                    self.send_response(200)
                    self.send_header('Content-Type', 'application/json')
                    self.end_headers()
                    self.wfile.write(json.dumps(order).encode())
                else:
                    self.send_response(404)
                    self.end_headers()
                    self.wfile.write(b'Order not found')
            except ValueError:
                self.send_response(400)
                self.end_headers()
                self.wfile.write(b'Invalid order ID')
        
        elif self.path == '/actuator/health':
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({"status": "UP"}).encode())
        
        else:
            self.send_response(404)
            self.end_headers()
    
    def do_POST(self):
        if self.path == '/api/orders':
            content_length = int(self.headers['Content-Length'])
            post_data = self.rfile.read(content_length)
            
            try:
                order_data = json.loads(post_data.decode())
                global next_order_id
                
                # 生成模拟订单
                new_order = {
                    "id": next_order_id,
                    "orderNumber": f"ORD-{time.strftime('%Y%m%d')}-{next_order_id:03d}",
                    "userId": order_data.get('userId', 0),
                    "totalAmount": sum(item.get('unitPrice', 0) * item.get('quantity', 1) 
                                     for item in order_data.get('items', [])),
                    "status": "PENDING",
                    "createdAt": time.strftime('%Y-%m-%dT%H:%M:%SZ'),
                    "items": [
                        {
                            "id": i + 1,
                            "productId": item.get('productId', 0),
                            "productName": item.get('productName', 'Unknown'),
                            "quantity": item.get('quantity', 1),
                            "unitPrice": item.get('unitPrice', 0),
                            "totalPrice": item.get('unitPrice', 0) * item.get('quantity', 1)
                        }
                        for i, item in enumerate(order_data.get('items', []))
                    ]
                }
                
                mock_orders.append(new_order)
                next_order_id += 1
                
                self.send_response(201)
                self.send_header('Content-Type', 'application/json')
                self.send_header('Location', f'/api/orders/{new_order["id"]}')
                self.end_headers()
                self.wfile.write(json.dumps(new_order).encode())
                
            except json.JSONDecodeError:
                self.send_response(400)
                self.end_headers()
                self.wfile.write(b'Invalid JSON')
        
        else:
            self.send_response(404)
            self.end_headers()
    
    def do_PUT(self):
        if self.path.endswith('/status'):
            try:
                order_id = int(self.path.split('/')[-2])
                order = next((o for o in mock_orders if o['id'] == order_id), None)
                
                if order:
                    content_length = int(self.headers['Content-Length'])
                    put_data = self.rfile.read(content_length)
                    status_data = json.loads(put_data.decode())
                    
                    order['status'] = status_data.get('status', order['status'])
                    
                    self.send_response(200)
                    self.send_header('Content-Type', 'application/json')
                    self.end_headers()
                    self.wfile.write(json.dumps(order).encode())
                else:
                    self.send_response(404)
                    self.end_headers()
                    self.wfile.write(b'Order not found')
                    
            except (ValueError, json.JSONDecodeError):
                self.send_response(400)
                self.end_headers()
                self.wfile.write(b'Invalid request')
        
        else:
            self.send_response(404)
            self.end_headers()
    
    def log_message(self, format, *args):
        # 减少日志输出
        pass

def run_server(port=8080):
    server = HTTPServer(('localhost', port), OrderHandler)
    print(f"🚀 Mock服务器启动在 http://localhost:{port}")
    print(f"📋 可用API:")
    print(f"  GET  /api/orders           - 获取订单列表")
    print(f"  GET  /api/orders/{{id}}      - 获取订单详情")
    print(f"  POST /api/orders           - 创建订单")
    print(f"  PUT  /api/orders/{{id}}/status - 更新订单状态")
    print(f"  GET  /actuator/health      - 健康检查")
    print(f"\n📊 初始数据: {len(mock_orders)} 个订单")
    print(f"🔧 按 Ctrl+C 停止服务器")
    
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n🛑 服务器已停止")
        server.server_close()

if __name__ == '__main__':
    run_server()