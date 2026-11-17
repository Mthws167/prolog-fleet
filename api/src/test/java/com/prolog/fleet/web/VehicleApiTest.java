package com.prolog.fleet.web;

import tools.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.hasKey;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class VehicleApiTest extends IntegrationTest {

    static Map<String, Object> newVehicle(String plate) {
        return Map.of("plate", plate, "brand", "Volvo", "model", "VM 270", "typeId", 1,
                "manufactureYear", 2024, "modelYear", 2025, "odometerKm", 1200, "status", "ACTIVE");
    }

    @Test
    void listsVehiclesWithoutTiresWithPaginationAndFilters() throws Exception {
        getJson("/api/v1/vehicles?size=3&sort=plate&direction=asc")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(8))
                .andExpect(jsonPath("$.content.length()").value(3))
                .andExpect(jsonPath("$.content[0].plate").value("CRT5A67"))
                .andExpect(jsonPath("$.content", everyItem(not(hasKey("positions")))));

        getJson("/api/v1/vehicles?status=INACTIVE").andExpect(jsonPath("$.content[0].plate").value("OLD1234"));
        getJson("/api/v1/vehicles?search=sprinter").andExpect(jsonPath("$.totalElements").value(1));
        getJson("/api/v1/vehicles?sort=hack").andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("INVALID_SORT"));
        getJson("/api/v1/vehicles?size=500").andExpect(status().isBadRequest());
    }

    @Test
    void getsVehicleWithTiresAndPositions() throws Exception {
        getJson("/api/v1/vehicles/{id}", vehicleId("QWE4F56"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.type.name").value("Truck"))
                .andExpect(jsonPath("$.positions.length()").value(10))
                .andExpect(jsonPath("$.mountedTires").value(10))
                .andExpect(jsonPath("$.positions[0].position.code").value("111"))
                .andExpect(jsonPath("$.positions[0].position.axleType").value("FRONT"))
                .andExpect(jsonPath("$.positions[0].tire.fireNumber").value("PN0011"))
                .andExpect(jsonPath("$.positions[6].position.code").value("311"))
                .andExpect(jsonPath("$.positions[6].tire.fireNumber").value("PN0019"));
        getJson("/api/v1/vehicles/{id}", vehicleId("SCA2C19"))
                .andExpect(jsonPath("$.mountedTires").value(0))
                .andExpect(jsonPath("$.positions[6].tire").isEmpty());
        getJson("/api/v1/vehicles/999999")
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("VEHICLE_NOT_FOUND"))
                .andExpect(jsonPath("$.detail").value("Veículo 999999 não encontrado"));
    }

    @Test
    void createsVehicleAndRejectsDuplicatesAndInvalidData() throws Exception {
        postJson("/api/v1/vehicles", newVehicle("NEW-1A23"))
                .andExpect(status().isCreated())
                .andExpect(header().exists("Location"))
                .andExpect(jsonPath("$.plate").value("NEW1A23"))
                .andExpect(jsonPath("$.positions.length()").value(10));

        postJson("/api/v1/vehicles", newVehicle("NEW1A23"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("PLATE_ALREADY_EXISTS"));

        postJson("/api/v1/vehicles", newVehicle("XX12"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.errors[0].field").value("plate"));

        Map<String, Object> badYears = new java.util.HashMap<>(newVehicle("BAD1A23"));
        badYears.put("modelYear", 2027);
        postJson("/api/v1/vehicles", badYears)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("INVALID_MODEL_YEAR"));
    }

    @Test
    void validationMessagesAreAlwaysInPortuguese() throws Exception {
        Map<String, Object> body = new java.util.HashMap<>(newVehicle("LOC1A23"));
        body.put("manufactureYear", 1800);
        perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/api/v1/vehicles")
                .header("Accept-Language", "en-US")
                .contentType(org.springframework.http.MediaType.APPLICATION_JSON)
                .content(json.writeValueAsString(body)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors[0].field").value("manufactureYear"))
                .andExpect(jsonPath("$.errors[0].message").value(org.hamcrest.Matchers.containsString("deve ser maior")));
    }

    @Test
    void updateRejectsOdometerDecreaseAndTypeChangeWithTires() throws Exception {
        long id = vehicleId("RTA1B23");
        Map<String, Object> body = new java.util.HashMap<>(newVehicle("RTA1B23"));
        body.remove("plate");
        body.put("odometerKm", 100);
        putJson("/api/v1/vehicles/{id}", body, id)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("ODOMETER_DECREASE"));

        body.put("odometerKm", 190000);
        body.put("typeId", id("select id from vehicle_type where name = 'Van'"));
        putJson("/api/v1/vehicles/{id}", body, id)
                .andExpect(jsonPath("$.code").value("TYPE_CHANGE_WITH_TIRES"));

        body.put("typeId", id("select id from vehicle_type where name = 'Truck'"));
        body.put("status", "INACTIVE");
        putJson("/api/v1/vehicles/{id}", body, id)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("INACTIVE"))
                .andExpect(jsonPath("$.odometerKm").value(190000));
    }

    @Test
    void mountsAndUnmountsTiresRespectingPositionRules() throws Exception {
        long truck = vehicleId("SCA2C19");
        long available = tireId("PN0031");

        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", available, "positionCode", "111"), vehicleId("QWE4F56"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("POSITION_OCCUPIED"));

        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", available, "positionCode", "122"), truck)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("POSITION_NOT_IN_DIAGRAM"));

        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", tireId("PN0038"), "positionCode", "311"), truck)
                .andExpect(jsonPath("$.code").value("TIRE_NOT_AVAILABLE"));

        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", tireId("PN0001"), "positionCode", "311"), truck)
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("TIRE_ALREADY_MOUNTED"));

        // Vincular é livre, um lado por vez: o primeiro pneu do eixo 3 entra só do lado direito
        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", tireId("PN0032"), "positionCode", "321"), truck)
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.mountedTires").value(1));

        // Eixo 3 já tem pneu 295/80 R22.5 (321): pneu 275/80 R22.5 é recusado
        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", tireId("PN0035"), "positionCode", "311"), truck)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("AXLE_DIMENSION_MISMATCH"));
        getJson("/api/v1/tires/{id}", tireId("PN0035")).andExpect(jsonPath("$.tire.status").value("AVAILABLE"));

        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", available, "positionCode", "311"), truck)
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.mountedTires").value(2))
                .andExpect(jsonPath("$.positions[6].tire.fireNumber").value("PN0031"))
                .andExpect(jsonPath("$.positions[6].tire.status").value("IN_USE"));

        // Eixo 3 com 2 pneus à esquerda e 1 à direita: tirar um da esquerda volta ao equilíbrio
        postJson("/api/v1/vehicles/{id}/tires", Map.of("tireId", tireId("PN0033"), "positionCode", "312"), truck)
                .andExpect(status().isCreated());
        deleteJson("/api/v1/vehicles/{id}/tires/{tireId}?destination=UNDER_ANALYSIS", truck, available)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mountedTires").value(2));

        getJson("/api/v1/tires/{id}", available)
                .andExpect(jsonPath("$.tire.status").value("UNDER_ANALYSIS"))
                .andExpect(jsonPath("$.currentMounting").isEmpty())
                .andExpect(jsonPath("$.history[0].positionCode").value("311"))
                .andExpect(jsonPath("$.history[0].vehiclePlate").value("SCA2C19"));

        deleteJson("/api/v1/vehicles/{id}/tires/{tireId}", truck, available)
                .andExpect(jsonPath("$.code").value("TIRE_NOT_ON_VEHICLE"));
    }

    @Test
    void unmountCannotLeaveOneSideOfTheAxleWithFewerTires() throws Exception {
        long truck = vehicleId("QWE4F56");
        // Eixo 3 completo (311, 312, 321, 322): qualquer desvínculo deixaria um lado com menos pneus
        deleteJson("/api/v1/vehicles/{id}/tires/{tireId}", truck, tireId("PN0019"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("AXLE_UNBALANCED"));
        getJson("/api/v1/tires/{id}", tireId("PN0019"))
                .andExpect(jsonPath("$.tire.status").value("IN_USE"))
                .andExpect(jsonPath("$.currentMounting.positionCode").value("311"));

        // Rodado simples: o eixo dianteiro precisa de um pneu de cada lado
        deleteJson("/api/v1/vehicles/{id}/tires/{tireId}", truck, tireId("PN0011"))
                .andExpect(jsonPath("$.code").value("AXLE_UNBALANCED"));
    }

    @Test
    void replacesTireInTheSamePositionKeepingTheAxleBalanced() throws Exception {
        long truck = vehicleId("QWE4F56");
        long current = tireId("PN0019");
        String url = "/api/v1/vehicles/{id}/tires/{tireId}/replacement";

        postJson(url, Map.of(), truck, current)
                .andExpect(status().isBadRequest());
        postJson(url, Map.of("newTireId", current), truck, current)
                .andExpect(jsonPath("$.code").value("SAME_TIRE"));
        postJson(url, Map.of("newTireId", tireId("PN0001")), truck, current)
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("TIRE_ALREADY_MOUNTED"));
        postJson(url, Map.of("newTireId", tireId("PN0038")), truck, current)
                .andExpect(jsonPath("$.code").value("TIRE_NOT_AVAILABLE"));
        postJson(url, Map.of("newTireId", tireId("PN0035")), truck, current)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("AXLE_DIMENSION_MISMATCH"));
        postJson(url, Map.of("newTireId", tireId("PN0031")), truck, tireId("PN0001"))
                .andExpect(jsonPath("$.code").value("TIRE_NOT_ON_VEHICLE"));

        postJson(url, Map.of("newTireId", tireId("PN0031"), "destination", "UNDER_ANALYSIS"), truck, current)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mountedTires").value(10))
                .andExpect(jsonPath("$.positions[6].position.code").value("311"))
                .andExpect(jsonPath("$.positions[6].tire.fireNumber").value("PN0031"))
                .andExpect(jsonPath("$.positions[6].tire.status").value("IN_USE"));

        getJson("/api/v1/tires/{id}", current)
                .andExpect(jsonPath("$.tire.status").value("UNDER_ANALYSIS"))
                .andExpect(jsonPath("$.currentMounting").isEmpty())
                .andExpect(jsonPath("$.history[0].positionCode").value("311"));
        getJson("/api/v1/tires/{id}", tireId("PN0031"))
                .andExpect(jsonPath("$.currentMounting.positionCode").value("311"))
                .andExpect(jsonPath("$.currentMounting.vehiclePlate").value("QWE4F56"));
    }

    @Test
    void databaseForbidsTwoActiveTiresInSamePosition() {
        long truck = vehicleId("QWE4F56");
        long position = id("select tire_position_id from tire_mounting where vehicle_id = ? and removed_at is null limit 1", truck);
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> jdbc.update(
                        "insert into tire_mounting (vehicle_id, tire_id, tire_position_id, mounted_at) values (?, ?, ?, now())",
                        truck, tireId("PN0031"), position))
                .isInstanceOf(org.springframework.dao.DataIntegrityViolationException.class);
    }

    @Test
    void uploadsAndDownloadsPhotosValidatingRealFileType() throws Exception {
        long id = vehicleId("VAN7D89");
        byte[] png = {(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3};
        JsonNode photo = body(perform(multipart("/api/v1/vehicles/{id}/photos", id)
                .file(new MockMultipartFile("file", "../frente.png", "image/png", png)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.fileName").value("frente.png"))
                .andExpect(jsonPath("$.contentType").value("image/png")));

        getJson("/api/v1/vehicles/{id}/photos/{photoId}/content", id, photo.get("id").asLong())
                .andExpect(status().isOk())
                .andExpect(header().string("Content-Type", "image/png"))
                .andExpect(header().string("X-Content-Type-Options", "nosniff"))
                .andExpect(content().bytes(png));

        perform(multipart("/api/v1/vehicles/{id}/photos", id)
                .file(new MockMultipartFile("file", "x.png", "image/png", "<script>".getBytes())))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("UNSUPPORTED_FILE_TYPE"));

        getJson("/api/v1/vehicles/{id}", id).andExpect(jsonPath("$.photos.length()").value(1));
        assertThat(id).isPositive();
    }

    @Test
    void listsVehicleTypesWithDiagrams() throws Exception {
        getJson("/api/v1/vehicle-types")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(5))
                .andExpect(jsonPath("$[?(@.name == 'Carreta')].positions.length()").value(12));
    }
}
