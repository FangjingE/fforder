#!/bin/bash

echo "🔍 Java环境验证脚本"
echo "========================================"

# 检查Java
echo "1. 检查Java安装..."
java_version=$(java -version 2>&1 | head -1 | cut -d'"' -f2)
if [[ $java_version == 17* ]]; then
    echo "   ✅ Java版本: $java_version"
else
    echo "   ❌ Java版本: $java_version (需要Java 17)"
fi

# 检查JAVA_HOME
echo "2. 检查JAVA_HOME..."
if [ -n "$JAVA_HOME" ]; then
    echo "   ✅ JAVA_HOME: $JAVA_HOME"
else
    echo "   ⚠️  JAVA_HOME未设置"
fi

# 检查Maven
echo "3. 检查Maven..."
mvn_version=$(mvn -version 2>&1 | head -1)
if command -v mvn &> /dev/null; then
    echo "   ✅ Maven: $mvn_version"
else
    echo "   ❌ Maven未安装"
fi

# 检查项目结构
echo "4. 检查项目结构..."
cd order-service 2>/dev/null
if [ $? -eq 0 ]; then
    echo "   ✅ 项目目录: order-service/"
    
    # 检查pom.xml
    if [ -f "pom.xml" ]; then
        echo "   ✅ pom.xml存在"
        
        # 检查Spring Boot版本
        spring_version=$(grep -oP '(?<=<version>).*?(?=</version>)' pom.xml | head -1)
        echo "   📦 Spring Boot: $spring_version"
    else
        echo "   ❌ pom.xml不存在"
    fi
    
    # 检查主类
    if find src/main/java -name "*Application.java" | grep -q .; then
        echo "   ✅ 主类存在"
    else
        echo "   ⚠️  未找到主类"
    fi
else
    echo "   ❌ order-service目录不存在"
fi

echo ""
echo "========================================"
echo "📊 环境状态总结:"

# 测试编译
echo "5. 测试编译..."
cd /home/fanglaozu/projects/fforder/order-service 2>/dev/null
if [ $? -eq 0 ]; then
    echo "   尝试快速编译..."
    timeout 30 mvn compile -DskipTests -q 2>&1
    if [ $? -eq 0 ]; then
        echo "   ✅ 编译成功!"
    else
        echo "   ⚠️  编译可能需要更多时间或依赖"
    fi
fi

echo ""
echo "========================================"
echo "🚀 启动建议:"
echo "1. 如果编译成功，运行: mvn spring-boot:run -Dspring-boot.run.profiles=local"
echo "2. 访问: http://localhost:8080"
echo "3. 查看H2控制台: http://localhost:8080/h2-console"
echo ""
echo "🔧 如果遇到网络问题:"
echo "   - 已配置阿里云Maven镜像"
echo "   - 第一次运行需要下载依赖，请耐心等待"
echo "   - 可以尝试: mvn dependency:go-offline (提前下载所有依赖)"