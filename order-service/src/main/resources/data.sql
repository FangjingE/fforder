-- 插入测试订单数据
INSERT INTO orders (order_number, user_id, total_amount, status) VALUES
('ORD-20240327-001', 1001, 2999.99, 'PENDING'),
('ORD-20240327-002', 1002, 1599.50, 'CONFIRMED'),
('ORD-20240327-003', 1003, 899.00, 'SHIPPED');

-- 插入测试订单项数据
INSERT INTO order_items (order_id, product_id, product_name, quantity, unit_price, total_price) VALUES
(1, 101, '智能手机', 1, 2999.99, 2999.99),
(2, 102, '笔记本电脑', 1, 1599.50, 1599.50),
(3, 103, '无线耳机', 2, 449.50, 899.00);