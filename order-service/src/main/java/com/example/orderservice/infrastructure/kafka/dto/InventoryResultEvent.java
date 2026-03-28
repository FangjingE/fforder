package com.example.orderservice.infrastructure.kafka.dto;

import lombok.Data;

@Data
public class InventoryResultEvent {
    private Long orderId;
    private Boolean success;
}
