package com.example.orderservice.application;

import com.example.orderservice.api.dto.CreateOrderRequest;
import com.example.orderservice.api.dto.CreateOrderResponse;
import com.example.orderservice.api.dto.OrderResponse;
import com.example.orderservice.application.exception.BusinessException;
import com.example.orderservice.application.exception.NotFoundException;
import com.example.orderservice.domain.model.Order;
import com.example.orderservice.domain.model.OrderStatus;
import com.example.orderservice.domain.repository.OrderRepository;
import com.example.orderservice.infrastructure.kafka.OrderKafkaProducer;
import com.example.orderservice.infrastructure.kafka.dto.InventoryResultEvent;
import com.example.orderservice.infrastructure.kafka.dto.OrderCreateEvent;
import com.example.orderservice.infrastructure.redis.RedisIdempotencyService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import reactor.core.publisher.Mono;

import java.time.Duration;
import java.time.LocalDateTime;

@Slf4j
@Service
@RequiredArgsConstructor
public class OrderApplicationService {

    private static final Duration IDEMPOTENT_TTL = Duration.ofSeconds(5);

    private final OrderRepository orderRepository;
    private final RedisIdempotencyService idempotencyService;
    private final OrderKafkaProducer orderKafkaProducer;

    public Mono<CreateOrderResponse> createOrder(CreateOrderRequest request) {
        String idempotentKey = buildIdempotentKey(request);

        return idempotencyService.acquire(idempotentKey, IDEMPOTENT_TTL)
                .flatMap(acquired -> {
                    if (!acquired) {
                        return Mono.error(new BusinessException("Duplicate create-order request, please retry later"));
                    }
                    return createAndPublish(request);
                });
    }

    public Mono<OrderResponse> getOrder(Long orderId) {
        return orderRepository.findById(orderId)
                .switchIfEmpty(Mono.error(new NotFoundException("Order not found: " + orderId)))
                .map(this::toResponse);
    }

    public Mono<Void> handleInventoryResult(InventoryResultEvent event) {
        return orderRepository.findById(event.getOrderId())
                .switchIfEmpty(Mono.error(new NotFoundException("Order not found: " + event.getOrderId())))
                .flatMap(order -> {
                    OrderStatus nextStatus = Boolean.TRUE.equals(event.getSuccess()) ? OrderStatus.SUCCESS : OrderStatus.FAIL;
                    order.setStatus(nextStatus);
                    return orderRepository.save(order)
                            .doOnNext(saved -> log.info("Order status updated by inventory result, orderId={}, status={}",
                                    saved.getId(), saved.getStatus()));
                })
                .then();
    }

    private Mono<CreateOrderResponse> createAndPublish(CreateOrderRequest request) {
        Order initOrder = Order.builder()
                .userId(request.getUserId())
                .productId(request.getProductId())
                .amount(request.getAmount())
                .status(OrderStatus.INIT)
                .createdAt(LocalDateTime.now())
                .build();

        return orderRepository.save(initOrder)
                .flatMap(savedOrder -> {
                    savedOrder.setStatus(OrderStatus.PROCESSING);
                    return orderRepository.save(savedOrder);
                })
                .flatMap(processingOrder -> orderKafkaProducer.sendOrderCreateEvent(OrderCreateEvent.builder()
                                .orderId(processingOrder.getId())
                                .userId(processingOrder.getUserId())
                                .productId(processingOrder.getProductId())
                                .amount(processingOrder.getAmount())
                                .build())
                        .thenReturn(new CreateOrderResponse(processingOrder.getId(), OrderStatus.PROCESSING))
                )
                .doOnNext(resp -> log.info("Order created and set to PROCESSING, orderId={}", resp.getOrderId()));
    }

    private OrderResponse toResponse(Order order) {
        return OrderResponse.builder()
                .id(order.getId())
                .userId(order.getUserId())
                .productId(order.getProductId())
                .amount(order.getAmount())
                .status(order.getStatus())
                .createdAt(order.getCreatedAt())
                .build();
    }

    private String buildIdempotentKey(CreateOrderRequest request) {
        return "order:idempotent:" + request.getUserId() + ":" + request.getProductId() + ":" + request.getAmount();
    }
}
