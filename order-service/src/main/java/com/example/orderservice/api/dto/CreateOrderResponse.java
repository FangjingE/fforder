package com.example.orderservice.api.dto;

import com.example.orderservice.domain.model.OrderStatus;
import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class CreateOrderResponse {
    private Long orderId;
    private OrderStatus status;
}
