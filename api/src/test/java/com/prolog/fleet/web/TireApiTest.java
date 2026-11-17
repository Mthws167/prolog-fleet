package com.prolog.fleet.web;

import org.junit.jupiter.api.Test;

import java.util.HashMap;
import java.util.Map;

import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.is;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class TireApiTest extends IntegrationTest {

    static Map<String, Object> newTire(String fireNumber) {
        Map<String, Object> body = new HashMap<>();
        body.put("fireNumber", fireNumber);
        body.put("brand", "Continental");
        body.put("width", 295);
        body.put("aspectRatio", 80);
        body.put("rim", 22.5);
        body.put("acquisitionCost", 2650.00);
        body.put("recommendedPressurePsi", 110);
        return body;
    }

    @Test
    void createsTireAsAvailableAndRejectsDuplicateFireNumber() throws Exception {
        postJson("/api/v1/tires", newTire("pn0500"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.tire.fireNumber").value("PN0500"))
                .andExpect(jsonPath("$.tire.status").value("AVAILABLE"))
                .andExpect(jsonPath("$.tire.dimension.label").value("295/80 R22.5"))
                .andExpect(jsonPath("$.history.length()").value(0));

        postJson("/api/v1/tires", newTire("PN0500"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("FIRE_NUMBER_ALREADY_EXISTS"));
    }

    @Test
    void validatesTirePayload() throws Exception {
        Map<String, Object> body = newTire("PN0501");
        body.put("width", 50);
        body.put("recommendedPressurePsi", 0);
        postJson("/api/v1/tires", body)
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.length()").value(2));

        Map<String, Object> unknown = newTire("PN0502");
        unknown.put("status", "IN_USE");
        postJson("/api/v1/tires", unknown).andExpect(status().isBadRequest());
    }

    @Test
    void listsWithFiltersAndPagination() throws Exception {
        getJson("/api/v1/tires?status=AVAILABLE&size=100")
                .andExpect(jsonPath("$.totalElements").value(7));
        getJson("/api/v1/tires?search=bridgestone&size=2")
                .andExpect(jsonPath("$.totalElements").value(6))
                .andExpect(jsonPath("$.totalPages").value(3));
        getJson("/api/v1/tires?status=AVAILABLE&width=275&aspectRatio=80&rim=22.5")
                .andExpect(jsonPath("$.totalElements").value(2))
                .andExpect(jsonPath("$.content[*].dimension.label", everyItem(is("275/80 R22.5"))));
        getJson("/api/v1/tires?status=WRONG").andExpect(status().isBadRequest());
    }

    @Test
    void registersPressureAndMovesStatus() throws Exception {
        long id = tireId("PN0031");
        patchJson("/api/v1/tires/{id}/pressure", Map.of("pressurePsi", 104.5), id)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tire.currentPressurePsi").value(104.5))
                .andExpect(jsonPath("$.tire.pressureMeasuredAt").isNotEmpty());

        patchJson("/api/v1/tires/{id}/status", Map.of("status", "UNDER_ANALYSIS"), id)
                .andExpect(jsonPath("$.tire.status").value("UNDER_ANALYSIS"));
        patchJson("/api/v1/tires/{id}/status", Map.of("status", "IN_USE"), id)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("STATUS_REQUIRES_MOUNTING"));
        patchJson("/api/v1/tires/{id}/status", Map.of("status", "DISCARDED"), id).andExpect(status().isOk());
        patchJson("/api/v1/tires/{id}/status", Map.of("status", "AVAILABLE"), id)
                .andExpect(jsonPath("$.code").value("TIRE_DISCARDED"));

        patchJson("/api/v1/tires/{id}/status", Map.of("status", "AVAILABLE"), tireId("PN0001"))
                .andExpect(jsonPath("$.code").value("STATUS_REQUIRES_MOUNTING"));
    }

    @Test
    void updatesRegistrationAndShowsCurrentMounting() throws Exception {
        long id = tireId("PN0001");
        Map<String, Object> body = newTire("IGNORED");
        body.remove("fireNumber");
        body.put("brand", "Michelin X");
        putJson("/api/v1/tires/{id}", body, id)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tire.brand").value("Michelin X"))
                .andExpect(jsonPath("$.tire.fireNumber").value("PN0001"))
                .andExpect(jsonPath("$.currentMounting.vehiclePlate").value("RTA1B23"))
                .andExpect(jsonPath("$.currentMounting.positionCode").value("111"));

        body.put("width", 275);
        putJson("/api/v1/tires/{id}", body, id)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("TIRE_DIMENSION_LOCKED"));
    }
}
