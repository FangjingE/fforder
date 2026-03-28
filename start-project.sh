#!/bin/bash

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}    FFOrder项目启动脚本${NC}"
echo -e "${BLUE}========================================${NC}"

# 检查Docker是否运行
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}错误: Docker服务未运行${NC}"
    echo "请先启动Docker服务: sudo service docker start"
    exit 1
fi

# 函数：显示服务状态
show_status() {
    echo -e "\n${YELLOW}服务状态:${NC}"
    echo "----------------------------------------"
    
    # 检查PostgreSQL
    if docker ps | grep -q fforder-postgres; then
        echo -e "PostgreSQL: ${GREEN}运行中${NC} (端口: 5432)"
    else
        echo -e "PostgreSQL: ${RED}未运行${NC}"
    fi
    
    # 检查Redis
    if docker ps | grep -q fforder-redis; then
        echo -e "Redis: ${GREEN}运行中${NC} (端口: 6379)"
    else
        echo -e "Redis: ${RED}未运行${NC}"
    fi
    
    # 检查Kafka（KRaft，无 Zookeeper）
    if docker ps | grep -q fforder-kafka; then
        echo -e "Kafka: ${GREEN}运行中${NC} (端口: 9092)"
    else
        echo -e "Kafka: ${RED}未运行${NC}"
    fi
    
    echo "----------------------------------------"
    echo -e "${YELLOW}管理界面:${NC}"
    echo "  Kafka UI: http://localhost:8082"
    echo "  Spring Boot（docker profile）: http://localhost:8090"
    echo "----------------------------------------"
}

# 函数：启动所有服务
start_services() {
    echo -e "\n${YELLOW}启动所有依赖服务...${NC}"
    docker compose up -d
    
    echo -e "\n${GREEN}等待服务启动...${NC}"
    sleep 10
    
    # 检查服务健康状态
    echo -e "\n${YELLOW}检查服务健康状态...${NC}"
    
    # 等待PostgreSQL
    echo -n "等待PostgreSQL..."
    for i in {1..30}; do
        if docker exec fforder-postgres pg_isready -U postgres > /dev/null 2>&1; then
            echo -e " ${GREEN}✓${NC}"
            break
        fi
        echo -n "."
        sleep 1
        if [ $i -eq 30 ]; then
            echo -e " ${RED}✗ 超时${NC}"
        fi
    done
    
    # 等待Redis
    echo -n "等待Redis..."
    for i in {1..30}; do
        if docker exec fforder-redis redis-cli ping > /dev/null 2>&1; then
            echo -e " ${GREEN}✓${NC}"
            break
        fi
        echo -n "."
        sleep 1
        if [ $i -eq 30 ]; then
            echo -e " ${RED}✗ 超时${NC}"
        fi
    done
    
    # 等待Kafka
    echo -n "等待Kafka..."
    for i in {1..60}; do
        if docker exec fforder-kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list > /dev/null 2>&1; then
            echo -e " ${GREEN}✓${NC}"
            break
        fi
        echo -n "."
        sleep 2
        if [ $i -eq 60 ]; then
            echo -e " ${RED}✗ 超时${NC}"
        fi
    done
    
    show_status
}

# 函数：停止所有服务
stop_services() {
    echo -e "\n${YELLOW}停止所有服务...${NC}"
    docker compose down
    echo -e "${GREEN}所有服务已停止${NC}"
}

# 函数：重启服务
restart_services() {
    echo -e "\n${YELLOW}重启所有服务...${NC}"
    docker compose restart
    echo -e "${GREEN}服务重启完成${NC}"
    sleep 5
    show_status
}

# 函数：查看日志
view_logs() {
    echo -e "\n${YELLOW}选择要查看的日志:${NC}"
    echo "1) PostgreSQL"
    echo "2) Redis"
    echo "3) Kafka"
    echo "4) Kafka UI"
    echo "5) 所有服务"
    echo "6) 返回"
    
    read -p "请选择 (1-6): " choice
    
    case $choice in
        1) docker logs -f fforder-postgres ;;
        2) docker logs -f fforder-redis ;;
        3) docker logs -f fforder-kafka ;;
        4) docker logs -f fforder-kafka-ui ;;
        5) docker compose logs -f ;;
        6) return ;;
        *) echo -e "${RED}无效选择${NC}" ;;
    esac
}

# 函数：创建Kafka主题
create_kafka_topics() {
    echo -e "\n${YELLOW}创建Kafka主题...${NC}"
    
    KT="/opt/kafka/bin/kafka-topics.sh"
    BS="localhost:9092"
    docker exec fforder-kafka "$KT" --bootstrap-server "$BS" --create --if-not-exists --topic order.create --partitions 3 --replication-factor 1
    docker exec fforder-kafka "$KT" --bootstrap-server "$BS" --create --if-not-exists --topic inventory.result --partitions 3 --replication-factor 1
    
    echo -e "${GREEN}Kafka主题创建完成${NC}"
    
    echo -e "\n${YELLOW}当前Kafka主题:${NC}"
    docker exec fforder-kafka "$KT" --bootstrap-server "$BS" --list
}

# 函数：运行项目
run_project() {
    echo -e "\n${YELLOW}启动Spring Boot应用...${NC}"
    
    # 检查是否在order-service目录
    if [ ! -f "pom.xml" ]; then
        cd order-service || exit 1
    fi
    
    # 使用Docker配置文件
    echo -e "${BLUE}使用配置文件: application-docker.yml${NC}"
    
    # 运行Maven
    if command -v mvn &> /dev/null; then
        echo -e "${GREEN}使用Maven启动应用...${NC}"
        mvn spring-boot:run -Dspring-boot.run.profiles=docker
    else
        echo -e "${RED}错误: Maven未安装${NC}"
        echo "请先安装Maven或使用IDE启动项目"
    fi
}

# 主菜单
while true; do
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}          主菜单${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo "1) 启动所有依赖服务"
    echo "2) 停止所有服务"
    echo "3) 重启服务"
    echo "4) 查看服务状态"
    echo "5) 查看日志"
    echo "6) 创建Kafka主题"
    echo "7) 启动Spring Boot应用"
    echo "8) 一键启动所有（服务+应用）"
    echo "9) 退出"
    
    read -p "请选择 (1-9): " choice
    
    case $choice in
        1) start_services ;;
        2) stop_services ;;
        3) restart_services ;;
        4) show_status ;;
        5) view_logs ;;
        6) create_kafka_topics ;;
        7) run_project ;;
        8) 
            start_services
            sleep 5
            create_kafka_topics
            sleep 2
            run_project
            ;;
        9) 
            echo -e "${GREEN}再见！${NC}"
            exit 0
            ;;
        *) echo -e "${RED}无效选择${NC}" ;;
    esac
done