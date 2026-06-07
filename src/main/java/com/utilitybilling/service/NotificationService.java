package com.utilitybilling.service;

import com.utilitybilling.entity.*;
import com.utilitybilling.repository.NotificationLogRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.UUID;

/**
 * Central notification/audit service that logs every business action into notification_logs.
 * Provides dedicated methods for each system action so controllers can verify events in Postman.
 */
@Service
public class NotificationService {

    private static final Logger logger = LoggerFactory.getLogger(NotificationService.class);

    private final NotificationLogRepository notificationLogRepository;
    private final EmailService emailService;

    public NotificationService(NotificationLogRepository notificationLogRepository, EmailService emailService) {
        this.notificationLogRepository = notificationLogRepository;
        this.emailService = emailService;
    }

    // ──────────────────────────────────────────────────────────
    // Customer lifecycle
    // ──────────────────────────────────────────────────────────

    @Transactional
    public void logCustomerCreated(Customer customer) {
        String message = String.format("Customer '%s' (National ID: %s) was registered successfully.",
                customer.getFullNames(), customer.getNationalId());
        saveLog(customer, NotificationLog.NotificationType.CUSTOMER_CREATED, message, customer.getId(), "Customer");
    }

    @Transactional
    public void logCustomerUpdated(Customer customer) {
        String message = String.format("Customer '%s' profile was updated.", customer.getFullNames());
        saveLog(customer, NotificationLog.NotificationType.CUSTOMER_UPDATED, message, customer.getId(), "Customer");
    }

    @Transactional
    public void logCustomerDeactivated(Customer customer) {
        String message = String.format("Customer '%s' was deactivated and cannot receive new bills.", customer.getFullNames());
        saveLog(customer, NotificationLog.NotificationType.CUSTOMER_DEACTIVATED, message, customer.getId(), "Customer");
    }

    // ──────────────────────────────────────────────────────────
    // Meter lifecycle
    // ──────────────────────────────────────────────────────────

    @Transactional
    public void logMeterCreated(Meter meter, Customer customer) {
        String message = String.format("Meter '%s' (%s) was registered for customer '%s'.",
                meter.getMeterNumber(), meter.getMeterType(), customer.getFullNames());
        saveLog(customer, NotificationLog.NotificationType.METER_CREATED, message, meter.getId(), "Meter");
    }

    @Transactional
    public void logMeterUpdated(Meter meter, Customer customer) {
        String message = String.format("Meter '%s' details were updated.", meter.getMeterNumber());
        saveLog(customer, NotificationLog.NotificationType.METER_UPDATED, message, meter.getId(), "Meter");
    }

    @Transactional
    public void logMeterDeactivated(Meter meter, Customer customer) {
        String message = String.format("Meter '%s' was deactivated. No new readings can be captured.", meter.getMeterNumber());
        saveLog(customer, NotificationLog.NotificationType.METER_DEACTIVATED, message, meter.getId(), "Meter");
    }

    // ──────────────────────────────────────────────────────────
    // Reading capture
    // ──────────────────────────────────────────────────────────

    @Transactional
    public void logReadingCaptured(MeterReading reading, Customer customer) {
        String message = String.format("Reading captured for meter '%s' (%s/%d): consumption = %s units.",
                reading.getMeter().getMeterNumber(),
                reading.getReadingMonth(), reading.getReadingYear(),
                reading.getConsumption());
        saveLog(customer, NotificationLog.NotificationType.READING_CAPTURED, message, reading.getId(), "MeterReading");
    }

    // ──────────────────────────────────────────────────────────
    // Tariff & configuration
    // ──────────────────────────────────────────────────────────

    @Transactional
    public void logTariffCreated(Tariff tariff) {
        String message = String.format("Tariff created: %s %s (v%d) starting %s.",
                tariff.getMeterType(), tariff.getTariffType(), tariff.getVersion(), tariff.getEffectiveDate());
        saveLog(null, NotificationLog.NotificationType.TARIFF_CREATED, message, tariff.getId(), "Tariff");
    }

    @Transactional
    public void logTariffActivated(Tariff tariff) {
        String message = String.format("Tariff '%s' (v%d) activated for %s. Previous active tariff deactivated.",
                tariff.getDescription(), tariff.getVersion(), tariff.getMeterType());
        saveLog(null, NotificationLog.NotificationType.TARIFF_ACTIVATED, message, tariff.getId(), "Tariff");
    }

    @Transactional
    public void logTierAdded(TariffTier tier, Tariff tariff) {
        String message = String.format("Tier added to tariff '%s': %s-%s units @ %s FRW/unit.",
                tariff.getDescription(), tier.getMinUnits(),
                tier.getMaxUnits() != null ? tier.getMaxUnits() : "∞",
                tier.getPricePerUnit());
        saveLog(null, NotificationLog.NotificationType.TIER_ADDED, message, tier.getId(), "TariffTier");
    }

    @Transactional
    public void logServiceChargeCreated(ServiceCharge charge) {
        String message = String.format("Service charge created: '%s' = %s FRW for %s.",
                charge.getName(), charge.getAmount(), charge.getMeterType());
        saveLog(null, NotificationLog.NotificationType.SERVICE_CHARGE_CREATED, message, charge.getId(), "ServiceCharge");
    }

    @Transactional
    public void logTaxConfigCreated(TaxConfig tax) {
        String message = String.format("Tax config created: '%s' = %s%% effective %s.",
                tax.getTaxName(), tax.getRate().multiply(BigDecimal.valueOf(100)), tax.getEffectiveDate());
        saveLog(null, NotificationLog.NotificationType.TAX_CONFIG_CREATED, message, tax.getId(), "TaxConfig");
    }

    @Transactional
    public void logPenaltyConfigCreated(PenaltyConfig penalty) {
        String message = String.format("Penalty config created: %s = %s FRW with %d-day grace period.",
                penalty.getPenaltyType(), penalty.getValue(), penalty.getGracePeriodDays());
        saveLog(null, NotificationLog.NotificationType.PENALTY_CONFIG_CREATED, message, penalty.getId(), "PenaltyConfig");
    }

    // ──────────────────────────────────────────────────────────
    // Billing lifecycle
    // ──────────────────────────────────────────────────────────

    @Transactional
    public void logBillGenerated(Bill bill, Customer customer) {
        String monthYear = bill.getBillingMonth() + "/" + bill.getBillingYear();
        String message = String.format("Dear %s, Your %s utility bill (%s) of %s FRW has been generated. Status: %s.",
                customer.getFullNames(), monthYear, bill.getBillReference(),
                bill.getTotalAmount(), bill.getStatus());
        String htmlBody = "<p>Dear " + customer.getFullNames() + ",</p>" +
                "<p>Your " + monthYear + " utility bill of " + bill.getTotalAmount() + " FRW has been successfully processed.</p>";

        NotificationLog log = saveLog(customer, NotificationLog.NotificationType.BILL_GENERATED, message,
                bill.getId(), "Bill");
        log.setEmailRecipient(customer.getEmail());
        log.setEmailSubject("Your Utility Bill - " + bill.getBillReference());
        notificationLogRepository.save(log);

        if (customer.getEmail() != null && !customer.getEmail().isBlank()) {
            emailService.sendEmail(customer.getEmail(), "Your Utility Bill - " + bill.getBillReference(), htmlBody);
        }
    }

    @Transactional
    public void logBillApproved(Bill bill, Customer customer) {
        String message = String.format("Bill '%s' for %s/%d has been approved. Amount: %s FRW.",
                bill.getBillReference(), bill.getBillingMonth(), bill.getBillingYear(), bill.getTotalAmount());
        saveLog(customer, NotificationLog.NotificationType.BILL_APPROVED, message, bill.getId(), "Bill");
    }

    // ──────────────────────────────────────────────────────────
    // Payment lifecycle
    // ──────────────────────────────────────────────────────────

    @Transactional
    public void logPaymentRecorded(Payment payment, Bill bill, Customer customer) {
        String message = String.format("Payment of %s FRW recorded for bill '%s' via %s. Outstanding balance: %s FRW.",
                payment.getAmountPaid(), bill.getBillReference(), payment.getPaymentMethod(),
                bill.getOutstandingBalance());
        saveLog(customer, NotificationLog.NotificationType.PAYMENT_RECORDED, message, payment.getId(), "Payment");
    }

    @Transactional
    public void logPaymentConfirmed(Payment payment, Bill bill, Customer customer) {
        String message = String.format("Dear %s, Your payment for bill '%s' has been received. Outstanding balance: 0 FRW.",
                customer.getFullNames(), bill.getBillReference());
        String htmlBody = "<p>Dear " + customer.getFullNames() + ",</p>" +
                "<p>Your payment for bill " + bill.getBillReference() + " has been received. Outstanding balance: 0 FRW.</p>";

        NotificationLog log = saveLog(customer, NotificationLog.NotificationType.PAYMENT_CONFIRMED, message,
                payment.getId(), "Payment");
        log.setEmailRecipient(customer.getEmail());
        log.setEmailSubject("Payment Confirmation - " + bill.getBillReference());
        notificationLogRepository.save(log);

        if (customer.getEmail() != null && !customer.getEmail().isBlank()) {
            emailService.sendEmail(customer.getEmail(), "Payment Confirmation - " + bill.getBillReference(), htmlBody);
        }
    }

    @Transactional
    public void logPartialPaymentRecorded(Payment payment, Bill bill, Customer customer) {
        String message = String.format("Partial payment of %s FRW recorded for bill '%s'. Remaining balance: %s FRW.",
                payment.getAmountPaid(), bill.getBillReference(), bill.getOutstandingBalance());
        saveLog(customer, NotificationLog.NotificationType.PARTIAL_PAYMENT_RECORDED, message, payment.getId(), "Payment");
    }

    // ──────────────────────────────────────────────────────────
    // User authentication
    // ──────────────────────────────────────────────────────────

    @Transactional
    public void logUserRegistered(AppUser user) {
        String message = String.format("User '%s' (%s) registered successfully.", user.getFullNames(), user.getEmail());
        saveLog(null, NotificationLog.NotificationType.USER_REGISTERED, message, user.getId(), "AppUser");
    }

    @Transactional
    public void logUserLoggedIn(AppUser user) {
        String message = String.format("User '%s' (%s) logged in at %s.",
                user.getFullNames(), user.getEmail(),
                LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")));
        saveLog(null, NotificationLog.NotificationType.USER_LOGGED_IN, message, user.getId(), "AppUser");
    }

    // ──────────────────────────────────────────────────────────
    // Generic helper
    // ──────────────────────────────────────────────────────────

    @Transactional
    public NotificationLog saveLog(Customer customer, NotificationLog.NotificationType type,
                                   String message, UUID relatedId, String relatedType) {
        NotificationLog log = new NotificationLog();
        log.setCustomer(customer);
        log.setMessage(message);
        log.setNotificationType(type);
        log.setRelatedEntityId(relatedId);
        log.setRelatedEntityType(relatedType);
        log.setCreatedAt(LocalDateTime.now());
        log.setSent(true);
        return notificationLogRepository.save(log);
    }

    public EmailService getEmailService() {
        return emailService;
    }

    public NotificationLogRepository getRepository() {
        return notificationLogRepository;
    }
}
