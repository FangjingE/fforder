package com.example.orderservice.api;

import com.example.orderservice.api.dto.CreateOrderRequest;
import com.example.orderservice.api.dto.CreateOrderResponse;
import com.example.orderservice.api.dto.OrderResponse;
import com.example.orderservice.application.OrderApplicationService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/orders")
@RequiredArgsConstructor
public class OrderController {

    private final OrderApplicationService orderApplicationService;

    @PostMapping
    public Mono<CreateOrderResponse> createOrder(@RequestBody CreateOrderRequest request) {
        return orderApplicationService.createOrder(request);
    }

    @GetMapping("/{id}")
    public Mono<OrderResponse> getOrder(@PathVariable("id") Long id) {
        return orderApplicationService.getOrder(id);
    }
}
