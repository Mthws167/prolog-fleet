package com.prolog.fleet.web;

import com.prolog.fleet.application.serviceorder.ServiceOrderCommands;
import com.prolog.fleet.application.serviceorder.ServiceOrderService;
import com.prolog.fleet.domain.shared.BusinessRuleException;
import tools.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Resoluções simultâneas de itens da mesma OS. A primeira transação resolve um item e segura o commit;
 * a segunda começa nesse intervalo. Sem o bloqueio da OS, a segunda não enxergava a primeira:
 * a OS ficava aberta com todos os itens resolvidos, ou o mesmo item era resolvido duas vezes.
 */
class ServiceOrderConcurrencyTest extends IntegrationTest {

    private static final long HOLD_MILLIS = 1500;

    @Autowired ServiceOrderService service;
    @Autowired PlatformTransactionManager txManager;

    @Test
    void lastItemsResolvedAtTheSameTimeCloseTheOrder() throws Exception {
        long[] ids = openOrderWithTwoItems();

        AtomicReference<Object> second = resolveWhileFirstHoldsCommit(ids[0], ids[1], ids[2]);

        assertThat(second.get()).isEqualTo("CLOSED");
        assertThat(jdbc.queryForObject("select status from service_order where id = ?", String.class, ids[0]))
                .isEqualTo("CLOSED");
    }

    @Test
    void sameItemResolvedAtTheSameTimeIsResolvedOnlyOnce() throws Exception {
        long[] ids = openOrderWithTwoItems();

        AtomicReference<Object> second = resolveWhileFirstHoldsCommit(ids[0], ids[1], ids[1]);

        assertThat(second.get()).isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("ITEM_ALREADY_RESOLVED");
        assertThat(jdbc.queryForObject("select count(*) from item_service where item_id = ?", Long.class, ids[1]))
                .isEqualTo(1L);
        assertThat(jdbc.queryForObject("select labor_cost from service_order_item where id = ?", BigDecimal.class,
                ids[1])).isEqualByComparingTo("50");
    }

    /** Resolve {@code firstItem} numa transação que espera antes do commit e, nesse meio-tempo, {@code secondItem}. */
    private AtomicReference<Object> resolveWhileFirstHoldsCommit(long orderId, long firstItem, long secondItem)
            throws Exception {
        long serviceType = jdbc.queryForObject("select id from service_type where name = 'Troca de óleo'", Long.class);
        CountDownLatch firstResolved = new CountDownLatch(1);
        AtomicReference<Throwable> firstError = new AtomicReference<>();
        AtomicReference<Object> secondResult = new AtomicReference<>();

        Thread first = new Thread(() -> {
            try {
                new TransactionTemplate(txManager).executeWithoutResult(status -> {
                    service.resolveItem(orderId, firstItem, resolution(serviceType, 50));
                    firstResolved.countDown();
                    sleep(HOLD_MILLIS);
                });
            } catch (Throwable t) {
                firstError.set(t);
                firstResolved.countDown();
            }
        });
        first.start();
        assertThat(firstResolved.await(10, TimeUnit.SECONDS)).isTrue();

        Thread secondThread = new Thread(() -> {
            try {
                secondResult.set(service.resolveItem(orderId, secondItem, resolution(serviceType, 70))
                        .order().getStatus().name());
            } catch (Throwable t) {
                secondResult.set(t);
            }
        });
        secondThread.start();
        first.join(15_000);
        secondThread.join(15_000);

        assertThat(firstError.get()).isNull();
        return secondResult;
    }

    private long[] openOrderWithTwoItems() throws Exception {
        Map<String, Object> body = new HashMap<>();
        body.put("vehicleId", vehicleId("SCA2C19"));
        body.put("odometerKm", 311000);
        body.put("executionType", "INTERNAL");
        body.put("collaboratorId", id("select id from collaborator where name = 'Carlos Mendes'"));
        body.put("items", List.of(Map.of("description", "Troca de óleo", "priority", "MEDIUM"),
                Map.of("description", "Ruído no freio", "priority", "HIGH")));
        JsonNode order = body(postJson("/api/v1/service-orders", body));
        return new long[] {order.get("id").asLong(), order.get("items").get(0).get("id").asLong(),
                order.get("items").get(1).get("id").asLong()};
    }

    private static ServiceOrderCommands.ResolveItem resolution(long serviceType, int laborCost) {
        return new ServiceOrderCommands.ResolveItem(
                List.of(new ServiceOrderCommands.ServiceInput(serviceType, "Execução", BigDecimal.TEN)),
                List.of(), BigDecimal.valueOf(laborCost), null);
    }

    private static void sleep(long millis) {
        try {
            Thread.sleep(millis);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException(e);
        }
    }
}
