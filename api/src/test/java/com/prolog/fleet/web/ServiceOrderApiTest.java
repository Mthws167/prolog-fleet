package com.prolog.fleet.web;

import tools.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class ServiceOrderApiTest extends IntegrationTest {

    Map<String, Object> internalOrder(long vehicleId, long km) {
        Map<String, Object> body = new HashMap<>();
        body.put("vehicleId", vehicleId);
        body.put("odometerKm", km);
        body.put("executionType", "INTERNAL");
        body.put("collaboratorId", id("select id from collaborator where name = 'Carlos Mendes'"));
        body.put("description", "Revisão");
        body.put("items", List.of(Map.of("description", "Troca de óleo", "priority", "MEDIUM"),
                Map.of("description", "Ruído no freio", "priority", "HIGH")));
        return body;
    }

    @Test
    void opensInternalOrderAndUpdatesVehicleOdometer() throws Exception {
        long vehicle = vehicleId("SCA2C19");
        postJson("/api/v1/service-orders", internalOrder(vehicle, 311000))
                .andExpect(status().isCreated())
                .andExpect(header().exists("Location"))
                .andExpect(jsonPath("$.status").value("OPEN"))
                .andExpect(jsonPath("$.vehicle.plate").value("SCA2C19"))
                .andExpect(jsonPath("$.collaborator.name").value("Carlos Mendes"))
                .andExpect(jsonPath("$.items.length()").value(2))
                .andExpect(jsonPath("$.items[0].status").value("PENDING"))
                .andExpect(jsonPath("$.costs.total").value(0));

        getJson("/api/v1/vehicles/{id}", vehicle).andExpect(jsonPath("$.odometerKm").value(311000));
    }

    @Test
    void validatesExecutorAndOdometer() throws Exception {
        long vehicle = vehicleId("SCA2C19");
        Map<String, Object> external = internalOrder(vehicle, 311000);
        external.put("executionType", "EXTERNAL");
        postJson("/api/v1/service-orders", external)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("INVALID_EXECUTOR"));

        postJson("/api/v1/service-orders", internalOrder(vehicle, 1000))
                .andExpect(jsonPath("$.code").value("ODOMETER_DECREASE"));

        Map<String, Object> noItems = internalOrder(vehicle, 311000);
        noItems.put("items", List.of());
        postJson("/api/v1/service-orders", noItems).andExpect(status().isBadRequest());

        Map<String, Object> missingSupplier = internalOrder(vehicle, 311000);
        missingSupplier.remove("collaboratorId");
        missingSupplier.put("executionType", "EXTERNAL");
        missingSupplier.put("supplierId", 999999);
        postJson("/api/v1/service-orders", missingSupplier).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("SUPPLIER_NOT_FOUND"));
    }

    @Test
    void resolvingAllItemsClosesOrderAndConsumesStock() throws Exception {
        long vehicle = vehicleId("SCA2C19");
        JsonNode order = body(postJson("/api/v1/service-orders", internalOrder(vehicle, 311000)));
        long orderId = order.get("id").asLong();
        long item1 = order.get("items").get(0).get("id").asLong();
        long item2 = order.get("items").get(1).get("id").asLong();
        long oil = id("select id from product where name = 'Óleo de motor 15W40'");
        long oilChange = id("select id from service_type where name = 'Troca de óleo'");
        BigDecimal stockBefore = jdbc.queryForObject("select stock_quantity from product where id = ?", BigDecimal.class, oil);

        postJson("/api/v1/service-orders/{id}/items/{itemId}/resolution", Map.of(
                "services", List.of(Map.of("serviceTypeId", oilChange, "description", "Drenagem", "cost", 80)),
                "products", List.of(Map.of("productId", oil, "quantity", 10)),
                "laborCost", 100), orderId, item1)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("OPEN"))
                .andExpect(jsonPath("$.items[0].status").value("RESOLVED"))
                .andExpect(jsonPath("$.items[0].products[0].unitCost").value(32.5))
                .andExpect(jsonPath("$.items[0].costs.total").value(505.0));

        BigDecimal stockAfter = jdbc.queryForObject("select stock_quantity from product where id = ?", BigDecimal.class, oil);
        assertThat(stockBefore.subtract(stockAfter)).isEqualByComparingTo("10");

        postJson("/api/v1/service-orders/{id}/items/{itemId}/resolution", Map.of("laborCost", 50), orderId, item1)
                .andExpect(jsonPath("$.code").value("ITEM_ALREADY_RESOLVED"));

        postJson("/api/v1/service-orders/{id}/items/{itemId}/resolution", Map.of("laborCost", 50, "notes", "ok"),
                orderId, item2)
                .andExpect(jsonPath("$.status").value("CLOSED"))
                .andExpect(jsonPath("$.closedAt").isNotEmpty())
                .andExpect(jsonPath("$.costs.labor").value(150.0))
                .andExpect(jsonPath("$.costs.total").value(555.0));

        postJson("/api/v1/service-orders/{id}/items", Map.of("description", "Novo", "priority", "LOW"), orderId)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("SERVICE_ORDER_CLOSED"));
    }

    @Test
    void insufficientStockRollsBackEverything() throws Exception {
        JsonNode order = body(postJson("/api/v1/service-orders", internalOrder(vehicleId("SCA2C19"), 311000)));
        long orderId = order.get("id").asLong();
        long itemId = order.get("items").get(0).get("id").asLong();
        long filter = id("select id from product where name = 'Filtro de óleo'");

        postJson("/api/v1/service-orders/{id}/items/{itemId}/resolution", Map.of(
                "products", List.of(Map.of("productId", filter, "quantity", 1000)), "laborCost", 0), orderId, itemId)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("INSUFFICIENT_STOCK"));

        getJson("/api/v1/service-orders/{id}", orderId).andExpect(jsonPath("$.items[0].status").value("PENDING"));
    }

    @Test
    void addsItemsListsWithFiltersAndHandlesAttachments() throws Exception {
        long orderId = id("select so.id from service_order so join vehicle v on v.id = so.vehicle_id where v.plate = 'VAN7D89'");
        postJson("/api/v1/service-orders/{id}/items", Map.of("description", "Retrovisor solto", "priority", "LOW"), orderId)
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.items.length()").value(3));

        getJson("/api/v1/service-orders?status=OPEN").andExpect(jsonPath("$.totalElements").value(3));
        getJson("/api/v1/service-orders?status=CLOSED&executionType=EXTERNAL")
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].supplier.cnpj").value("77.888.999/0001-81"));
        getJson("/api/v1/service-orders?vehicleId={v}", vehicleId("QWE4F56"))
                .andExpect(jsonPath("$.content[0].itemsPending").value(1))
                .andExpect(jsonPath("$.content[0].costs.total").value(535.0));

        byte[] pdf = "%PDF-1.4 laudo".getBytes();
        JsonNode attachment = body(perform(multipart("/api/v1/service-orders/{id}/attachments", orderId)
                .file(new MockMultipartFile("file", "laudo.pdf", "application/pdf", pdf)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.contentType").value("application/pdf")));

        getJson("/api/v1/service-orders/{id}/attachments/{a}/content", orderId, attachment.get("id").asLong())
                .andExpect(status().isOk())
                .andExpect(header().string("Content-Disposition",
                        org.hamcrest.Matchers.startsWith("attachment")));

        getJson("/api/v1/service-orders/{id}/attachments/{a}/content", orderId + 1000, attachment.get("id").asLong())
                .andExpect(status().isNotFound());
    }
}
