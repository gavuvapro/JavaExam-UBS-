package com.utilitybilling.dto.response;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Response DTO for notification logs.
 * Tracks all system-generated notifications for every business action.
 */
public record NotificationLogResponse(
    UUID id,
    UUID customerId,
    String customerName,
    String message,
    String notificationType,
    UUID relatedEntityId,
    String relatedEntityType,
    LocalDateTime createdAt,
    boolean sent,
    String emailRecipient,
    String emailSubject
) {}
