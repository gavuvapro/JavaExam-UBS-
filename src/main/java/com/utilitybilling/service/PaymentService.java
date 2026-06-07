package com.utilitybilling.service;

import com.utilitybilling.dto.request.PaymentRequest;
import com.utilitybilling.dto.response.PaymentResponse;
import com.utilitybilling.entity.*;
import com.utilitybilling.exception.BusinessRuleException;
import com.utilitybilling.exception.ResourceNotFoundException;
import com.utilitybilling.repository.AppUserRepository;
import com.utilitybilling.repository.BillRepository;
import com.utilitybilling.repository.PaymentRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Service handling payment recording against utility bills.
 * Supports partial payments, updates bill balances, and triggers email + notification on full payment.
 * Logs every payment action (PAYMENT_RECORDED, PARTIAL_PAYMENT_RECORDED, PAYMENT_CONFIRMED) to the audit log.
 * Note: DB trigger trg_after_payment_update also adds a safety notification log when bill reaches zero balance.
 */
@Service
public class PaymentService {

    private final PaymentRepository paymentRepository;
    private final BillRepository billRepository;
    private final AppUserRepository appUserRepository;
    private final NotificationService notificationService;

    public PaymentService(PaymentRepository paymentRepository, BillRepository billRepository,
                         AppUserRepository appUserRepository, NotificationService notificationService) {
        this.paymentRepository = paymentRepository;
        this.billRepository = billRepository;
        this.appUserRepository = appUserRepository;
        this.notificationService = notificationService;
    }

    @Transactional
    public PaymentResponse recordPayment(PaymentRequest request) {
        Bill bill = billRepository.findById(request.billId())
                .orElseThrow(() -> new ResourceNotFoundException("Bill", "id", request.billId()));

        if (bill.getStatus() == Bill.BillStatus.PAID) {
            throw new BusinessRuleException("Bill is already fully paid.");
        }

        if (request.amountPaid().compareTo(BigDecimal.ZERO) <= 0) {
            throw new BusinessRuleException("Amount paid must be greater than zero.");
        }

        if (request.amountPaid().compareTo(bill.getOutstandingBalance()) > 0) {
            throw new BusinessRuleException("Amount paid cannot exceed outstanding balance. Outstanding balance: " + bill.getOutstandingBalance());
        }

        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        String email = authentication != null ? authentication.getName() : null;
        AppUser recordedBy = null;
        if (email != null) {
            recordedBy = appUserRepository.findByEmail(email).orElse(null);
        }

        String reference = "PAY-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();

        Payment payment = new Payment();
        payment.setBill(bill);
        payment.setAmountPaid(request.amountPaid());
        payment.setPaymentMethod(Payment.PaymentMethod.valueOf(request.paymentMethod()));
        payment.setPaymentDate(request.paymentDate());
        payment.setReference(reference);
        payment.setRecordedBy(recordedBy);

        paymentRepository.save(payment);

        // Update bill amounts
        BigDecimal newAmountPaid = bill.getAmountPaid().add(request.amountPaid()).setScale(2, RoundingMode.HALF_UP);
        BigDecimal newOutstanding = bill.getTotalAmount().subtract(newAmountPaid).setScale(2, RoundingMode.HALF_UP);
        if (newOutstanding.compareTo(BigDecimal.ZERO) < 0) {
            newOutstanding = BigDecimal.ZERO;
        }

        bill.setAmountPaid(newAmountPaid);
        bill.setOutstandingBalance(newOutstanding);

        if (newOutstanding.compareTo(BigDecimal.ZERO) == 0) {
            bill.setStatus(Bill.BillStatus.PAID);
        }

        billRepository.save(bill);

        Customer customer = bill.getCustomer();

        // Log every payment action to notification log
        notificationService.logPaymentRecorded(payment, bill, customer);

        if (bill.getStatus() == Bill.BillStatus.PAID) {
            // Full payment - send confirmation email and log
            notificationService.logPaymentConfirmed(payment, bill, customer);
        } else {
            // Partial payment - log separately
            notificationService.logPartialPaymentRecorded(payment, bill, customer);
        }

        return mapToResponse(payment);
    }

    public Page<PaymentResponse> findAll(Pageable pageable) {
        return paymentRepository.findAll(pageable).map(this::mapToResponse);
    }

    public List<PaymentResponse> findByBillId(UUID billId) {
        return paymentRepository.findByBillId(billId).stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList());
    }

    private PaymentResponse mapToResponse(Payment payment) {
        return new PaymentResponse(
                payment.getId(),
                payment.getBill().getId(),
                payment.getBill().getBillReference(),
                payment.getAmountPaid(),
                payment.getPaymentMethod().name(),
                payment.getPaymentDate(),
                payment.getReference(),
                payment.getRecordedBy() != null ? payment.getRecordedBy().getId() : null,
                payment.getCreatedAt(),
                payment.getUpdatedAt()
        );
    }
}
