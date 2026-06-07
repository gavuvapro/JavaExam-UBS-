package com.utilitybilling.entity;

import jakarta.persistence.*;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Notification log entity capturing all system actions for audit and customer communication.
 * Records every business event: bill generation, approval, payment, CRUD operations, etc.
 */
@Entity
@Table(name = "notification_logs")
public class NotificationLog {

    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "customer_id", referencedColumnName = "id", nullable = true)
    private Customer customer;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String message;

    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private NotificationType notificationType;

    @Column
    private UUID relatedEntityId;

    @Column
    private String relatedEntityType;

    @Column(nullable = false)
    private LocalDateTime createdAt;

    @Column(nullable = false)
    private boolean sent = false;

    @Column
    private String emailRecipient;

    @Column
    private String emailSubject;

    /**
     * Comprehensive notification types covering all business actions.
     */
    public enum NotificationType {
        // Billing lifecycle
        BILL_GENERATED,
        BILL_APPROVED,
        BILL_OVERDUE,

        // Payment lifecycle
        PAYMENT_RECORDED,
        PAYMENT_CONFIRMED,      // full payment (balance = 0)
        PARTIAL_PAYMENT_RECORDED,

        // Customer lifecycle
        CUSTOMER_CREATED,
        CUSTOMER_UPDATED,
        CUSTOMER_DEACTIVATED,

        // Meter lifecycle
        METER_CREATED,
        METER_UPDATED,
        METER_DEACTIVATED,

        // Reading capture
        READING_CAPTURED,

        // Tariff & configuration
        TARIFF_CREATED,
        TARIFF_ACTIVATED,
        TIER_ADDED,
        SERVICE_CHARGE_CREATED,
        TAX_CONFIG_CREATED,
        PENALTY_CONFIG_CREATED,

        // User authentication
        USER_REGISTERED,
        USER_LOGGED_IN,

        // System
        SYSTEM_NOTIFICATION
    }

    public NotificationLog() {}

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public Customer getCustomer() { return customer; }
    public void setCustomer(Customer customer) { this.customer = customer; }

    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }

    public NotificationType getNotificationType() { return notificationType; }
    public void setNotificationType(NotificationType notificationType) { this.notificationType = notificationType; }

    public UUID getRelatedEntityId() { return relatedEntityId; }
    public void setRelatedEntityId(UUID relatedEntityId) { this.relatedEntityId = relatedEntityId; }

    public String getRelatedEntityType() { return relatedEntityType; }
    public void setRelatedEntityType(String relatedEntityType) { this.relatedEntityType = relatedEntityType; }

    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }

    public boolean isSent() { return sent; }
    public void setSent(boolean sent) { this.sent = sent; }

    public String getEmailRecipient() { return emailRecipient; }
    public void setEmailRecipient(String emailRecipient) { this.emailRecipient = emailRecipient; }

    public String getEmailSubject() { return emailSubject; }
    public void setEmailSubject(String emailSubject) { this.emailSubject = emailSubject; }
}
