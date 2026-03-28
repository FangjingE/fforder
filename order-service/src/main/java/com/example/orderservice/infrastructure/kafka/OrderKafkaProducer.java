package com.example.orderservice.infrastructure.kafka;

import com.example.orderservice.infrastructure.kafka.dto.OrderCreateEvent;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.apache.kafka.clients.producer.ProducerRecord;
import org.springframework.kafka.core.reactive.ReactiveKafkaProducerTemplate;
import org.springframework.stereotype.Component;
import reactor.core.publisher.Mono;

@Slf4j
@Component
@RequiredArgsConstructor
public class OrderKafkaProducer {

    private final ReactiveKafkaProducerTemplate<String, String> producerTemplate;
    private final ObjectMapper objectMapper;

    public Mono<Void> sendOrderCreateEvent(OrderCreateEvent event) {
        return Mono.fromCallable(() -> objectMapper.writeValueAsString(event))
                .onErrorMap(JsonProcessingException.class, ex -> new IllegalStateException("Serialize order event failed", ex))
                .flatMap(payload -> producerTemplate.send(new ProducerRecord<>(
                        KafkaTopics.ORDER_CREATE,
                        String.valueOf(event.getOrderId()),
                        payload
                )))
                .doOnNext(result -> log.info("Order create event sent, topic={}, partition={}, offset={}, orderId={}",
                        result.recordMetadata().topic(),
                        result.recordMetadata().partition(),
                        result.recordMetadata().offset(),
                        event.getOrderId()))
                .then();
    }
}
