package com.utilitybilling.controller;

import com.utilitybilling.dto.response.NotificationLogResponse;
import com.utilitybilling.entity.NotificationLog;
import com.utilitybilling.repository.NotificationLogRepository;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Comprehensive notification/audit log endpoints for verifying every system action.
 * All business events (billing, payment, customer, meter, tariff, auth) are logged and queryable here.
 */
@RestController
@RequestMapping("/api/notifications")
@PreAuthorize("hasAnyRole('ADMIN','FINANCE','OPERATOR')")
@SecurityRequirement(name = "bearerAuth")
@Tag(name = "Notification Logs & Audit", description = "Query system-generated audit logs for every business action. Verify all operations in Postman.")
public class NotificationController {

    private final NotificationLogRepository notificationLogRepository;

    public NotificationController(NotificationLogRepository notificationLogRepository) {
        this.notificationLogRepository = notificationLogRepository;
    }

    @Operation(summary = "List all notifications", description = "Returns every notification log in the system. Use this to verify all actions (billing, payments, customer changes, etc.) were recorded.")
    @ApiResponse(responseCode = "200", description = "All notification logs returned",
                 content = @Content(schema = @Schema(implementation = NotificationLogResponse.class)))
    @GetMapping
    public ResponseEntity<List<NotificationLogResponse>> listAll() {
        return ResponseEntity.ok(notificationLogRepository.findAll().stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList()));
    }

    @Operation(summary = "List notifications by customer", description = "Returns all notification logs for a specific customer ID.")
    @GetMapping("/customer/{customerId}")
    public ResponseEntity<List<NotificationLogResponse>> listByCustomer(
            @Parameter(description = "Customer UUID", required = true) @PathVariable UUID customerId) {
        return ResponseEntity.ok(notificationLogRepository.findByCustomerId(customerId).stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList()));
    }

    @Operation(summary = "List notifications by type", description = "Filter by notification type (e.g., BILL_GENERATED, PAYMENT_CONFIRMED, CUSTOMER_CREATED, METER_CREATED, READING_CAPTURED, TARIFF_ACTIVATED, etc.)")
    @GetMapping("/type/{type}")
    public ResponseEntity<List<NotificationLogResponse>> listByType(
            @Parameter(description = "Notification type enum value", example = "BILL_GENERATED", required = true)
            @PathVariable String type) {
        NotificationLog.NotificationType notificationType = NotificationLog.NotificationType.valueOf(type);
        return ResponseEntity.ok(notificationLogRepository.findByNotificationType(notificationType).stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList()));
    }

    @Operation(summary = "List notifications by entity type", description = "Filter by related entity type (e.g., Bill, Payment, Customer, Meter, MeterReading, Tariff, ServiceCharge, etc.)")
    @GetMapping("/entity-type/{entityType}")
    public ResponseEntity<List<NotificationLogResponse>> listByEntityType(
            @Parameter(description = "Entity type string", example = "Bill", required = true)
            @PathVariable String entityType) {
        return ResponseEntity.ok(notificationLogRepository.findByRelatedEntityType(entityType).stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList()));
    }

    @Operation(summary = "List notifications by related entity ID", description = "Find all notifications linked to a specific entity UUID (e.g., a specific bill or payment ID).")
    @GetMapping("/entity/{entityId}")
    public ResponseEntity<List<NotificationLogResponse>> listByEntityId(
            @Parameter(description = "Related entity UUID", required = true) @PathVariable UUID entityId) {
        return ResponseEntity.ok(notificationLogRepository.findByRelatedEntityId(entityId).stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList()));
    }

    @Operation(summary = "List notifications by customer and type", description = "Combined filter: customer ID + notification type (e.g., all BILL_GENERATED for a specific customer).")
    @GetMapping("/customer/{customerId}/type/{type}")
    public ResponseEntity<List<NotificationLogResponse>> listByCustomerAndType(
            @Parameter(description = "Customer UUID", required = true) @PathVariable UUID customerId,
            @Parameter(description = "Notification type", example = "BILL_GENERATED", required = true) @PathVariable String type) {
        NotificationLog.NotificationType notificationType = NotificationLog.NotificationType.valueOf(type);
        return ResponseEntity.ok(notificationLogRepository.findByCustomerIdAndNotificationType(customerId, notificationType).stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList()));
    }

    private NotificationLogResponse mapToResponse(NotificationLog n) {
        return new NotificationLogResponse(
                n.getId(),
                n.getCustomer() != null ? n.getCustomer().getId() : null,
                n.getCustomer() != null ? n.getCustomer().getFullNames() : null,
                n.getMessage(),
                n.getNotificationType().name(),
                n.getRelatedEntityId(),
                n.getRelatedEntityType(),
                n.getCreatedAt(),
                n.isSent(),
                n.getEmailRecipient(),
                n.getEmailSubject()
        );
    }
}
