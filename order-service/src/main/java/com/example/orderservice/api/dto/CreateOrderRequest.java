package com.example.orderservice.api.dto;

import lombok.Data;

import java.math.BigDecimal;

@Data
public class CreateOrderRequest {
    private Long userId;
    private Long productId;
    private BigDecimal amount;
}
