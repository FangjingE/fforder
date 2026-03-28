package com.example.test;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@SpringBootApplication
@RestController
public class TestApplication {
    
    @GetMapping("/")
    public String home() {
        return "✅ Spring Boot应用运行正常!";
    }
    
    @GetMapping("/health")
    public String health() {
        return "{\"status\": \"UP\"}";
    }
    
    @GetMapping("/api/test")
    public String test() {
        return "{\"message\": \"API测试成功\", \"timestamp\": \"" + System.currentTimeMillis() + "\"}";
    }
    
    public static void main(String[] args) {
        SpringApplication.run(TestApplication.class, args);
    }
}