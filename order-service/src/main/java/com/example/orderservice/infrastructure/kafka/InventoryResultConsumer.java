package com.example.orderservice.infrastructure.kafka;

import com.example.orderservice.application.OrderApplicationService;
import com.example.orderservice.infrastructure.kafka.dto.InventoryResultEvent;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.annotation.PostConstruct;
import jakarta.annotation.PreDestroy;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import reactor.core.Disposable;
import reactor.core.publisher.Mono;
import reactor.kafka.receiver.KafkaReceiver;
import reactor.kafka.receiver.ReceiverOptions;
import reactor.kafka.receiver.ReceiverRecord;

@Slf4j
@Component
@RequiredArgsConstructor
public class InventoryResultConsumer {

    private final ReceiverOptions<String, String> receiverOptions;
    private final ObjectMapper objectMapper;
    private final OrderApplicationService orderApplicationService;

    private Disposable subscription;

    @PostConstruct
    public void start() {
        subscription = KafkaReceiver.create(receiverOptions)
                .receive()
                .concatMap(this::consumeRecord)
                .subscribe(
                        ignored -> {
                        },
                        ex -> log.error("Inventory consumer stream terminated", ex),
                        () -> log.info("Inventory consumer stream completed")
                );
        log.info("InventoryResultConsumer started, topic={}", KafkaTopics.INVENTORY_RESULT);
    }

    @PreDestroy
    public void shutdown() {
        if (subscription != null && !subscription.isDisposed()) {
            subscription.dispose();
            log.info("InventoryResultConsumer stopped");
        }
    }

    private Mono<Void> consumeRecord(ReceiverRecord<String, String> record) {
        return parseEvent(record.value())
                .flatMap(orderApplicationService::handleInventoryResult)
                .doOnSuccess(v -> log.info("Consumed inventory result, orderId={}, payload={}",
                        extractOrderIdSafely(record.value()), record.value()))
                .onErrorResume(ex -> {
                    log.error("Consume inventory result failed, payload={}", record.value(), ex);
                    return Mono.empty();
                })
                .then(Mono.fromRunnable(record.receiverOffset()::acknowledge));
    }

    private Mono<InventoryResultEvent> parseEvent(String payload) {
        return Mono.fromCallable(() -> objectMapper.readValue(payload, InventoryResultEvent.class));
    }

    private Long extractOrderIdSafely(String payload) {
        try {
            return objectMapper.readValue(payload, InventoryResultEvent.class).getOrderId();
        } catch (Exception ex) {
            return null;
        }
    }
}
