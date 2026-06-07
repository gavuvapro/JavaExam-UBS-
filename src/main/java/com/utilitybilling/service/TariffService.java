package com.utilitybilling.service;

import com.utilitybilling.dto.request.PenaltyConfigRequest;
import com.utilitybilling.dto.request.ServiceChargeRequest;
import com.utilitybilling.dto.request.TariffRequest;
import com.utilitybilling.dto.request.TariffTierRequest;
import com.utilitybilling.dto.request.TaxConfigRequest;
import com.utilitybilling.dto.response.TariffResponse;
import com.utilitybilling.dto.response.TariffTierResponse;
import com.utilitybilling.entity.Meter;
import com.utilitybilling.entity.ServiceCharge;
import com.utilitybilling.entity.Tariff;
import com.utilitybilling.entity.TariffTier;
import com.utilitybilling.entity.TaxConfig;
import com.utilitybilling.entity.PenaltyConfig;
import com.utilitybilling.exception.BusinessRuleException;
import com.utilitybilling.exception.ResourceNotFoundException;
import com.utilitybilling.repository.ServiceChargeRepository;
import com.utilitybilling.repository.TariffRepository;
import com.utilitybilling.repository.TariffTierRepository;
import com.utilitybilling.repository.TaxConfigRepository;
import com.utilitybilling.repository.PenaltyConfigRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Service managing tariff configuration, tier pricing, service charges, tax rules, and penalties.
 * Enforces version auto-increment on new tariffs and only one active tariff per meter type.
 * Logs all configuration actions to notification/audit log.
 * Repository lookups use findFirstBy... to safely handle accidental duplicate active records.
 */
@Service
public class TariffService {

    private static final Logger logger = LoggerFactory.getLogger(TariffService.class);

    private final TariffRepository tariffRepository;
    private final TariffTierRepository tariffTierRepository;
    private final ServiceChargeRepository serviceChargeRepository;
    private final TaxConfigRepository taxConfigRepository;
    private final PenaltyConfigRepository penaltyConfigRepository;
    private final NotificationService notificationService;

    public TariffService(TariffRepository tariffRepository, TariffTierRepository tariffTierRepository,
                         ServiceChargeRepository serviceChargeRepository, TaxConfigRepository taxConfigRepository,
                         PenaltyConfigRepository penaltyConfigRepository, NotificationService notificationService) {
        this.tariffRepository = tariffRepository;
        this.tariffTierRepository = tariffTierRepository;
        this.serviceChargeRepository = serviceChargeRepository;
        this.taxConfigRepository = taxConfigRepository;
        this.penaltyConfigRepository = penaltyConfigRepository;
        this.notificationService = notificationService;
    }

    @Transactional
    public TariffResponse createTariff(TariffRequest request) {
        Tariff tariff = new Tariff();
        tariff.setMeterType(Meter.MeterType.valueOf(request.meterType()));
        tariff.setTariffType(Tariff.TariffType.valueOf(request.tariffType()));
        tariff.setUnitPrice(request.unitPrice());
        tariff.setEffectiveDate(request.effectiveDate());
        tariff.setDescription(request.description());
        tariff.setStatus(Tariff.TariffStatus.INACTIVE);

        Integer maxVersion = tariffRepository.findMaxVersionByMeterType(tariff.getMeterType()).orElse(0);
        tariff.setVersion(maxVersion + 1);

        tariffRepository.save(tariff);
        notificationService.logTariffCreated(tariff);
        return mapToResponse(tariff);
    }

    public Page<TariffResponse> findAllTariffs(Pageable pageable) {
        return tariffRepository.findAll(pageable).map(this::mapToResponse);
    }

    @Transactional
    public TariffResponse activateTariff(UUID id) {
        Tariff tariff = tariffRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Tariff", "id", id));

        tariffRepository.findFirstByMeterTypeAndStatusOrderByEffectiveDateDesc(tariff.getMeterType(), Tariff.TariffStatus.ACTIVE)
                .ifPresent(activeTariff -> {
                    activeTariff.setStatus(Tariff.TariffStatus.INACTIVE);
                    tariffRepository.save(activeTariff);
                    logger.info("Deactivated previous tariff {} for meter type {}", activeTariff.getId(), tariff.getMeterType());
                });

        tariff.setStatus(Tariff.TariffStatus.ACTIVE);
        tariffRepository.save(tariff);
        notificationService.logTariffActivated(tariff);
        return mapToResponse(tariff);
    }

    @Transactional
    public TariffResponse addTier(UUID tariffId, TariffTierRequest request) {
        Tariff tariff = tariffRepository.findById(tariffId)
                .orElseThrow(() -> new ResourceNotFoundException("Tariff", "id", tariffId));

        if (tariff.getTariffType() != Tariff.TariffType.TIER) {
            throw new BusinessRuleException("Tiers can only be added to TIER type tariffs.");
        }

        TariffTier tier = new TariffTier();
        tier.setTariff(tariff);
        tier.setMinUnits(request.minUnits());
        tier.setMaxUnits(request.maxUnits());
        tier.setPricePerUnit(request.pricePerUnit());
        tariffTierRepository.save(tier);
        notificationService.logTierAdded(tier, tariff);

        return mapToResponse(tariff);
    }

    @Transactional
    public ServiceCharge createServiceCharge(ServiceChargeRequest request) {
        ServiceCharge charge = new ServiceCharge();
        charge.setName(request.name());
        charge.setAmount(request.amount());
        charge.setMeterType(Meter.MeterType.valueOf(request.meterType()));
        charge.setEffectiveDate(request.effectiveDate());
        charge.setStatus(ServiceCharge.ChargeStatus.ACTIVE);
        serviceChargeRepository.save(charge);
        notificationService.logServiceChargeCreated(charge);
        return charge;
    }

    @Transactional
    public TaxConfig createTaxConfig(TaxConfigRequest request) {
        TaxConfig tax = new TaxConfig();
        tax.setTaxName(request.taxName());
        tax.setRate(request.rate());
        tax.setEffectiveDate(request.effectiveDate());
        tax.setStatus(TaxConfig.TaxStatus.ACTIVE);
        taxConfigRepository.save(tax);
        notificationService.logTaxConfigCreated(tax);
        return tax;
    }

    @Transactional
    public PenaltyConfig createPenaltyConfig(PenaltyConfigRequest request) {
        PenaltyConfig penalty = new PenaltyConfig();
        penalty.setPenaltyType(PenaltyConfig.PenaltyType.valueOf(request.penaltyType()));
        penalty.setValue(request.value());
        penalty.setGracePeriodDays(request.gracePeriodDays());
        penalty.setEffectiveDate(request.effectiveDate());
        penalty.setStatus(PenaltyConfig.PenaltyStatus.ACTIVE);
        penaltyConfigRepository.save(penalty);
        notificationService.logPenaltyConfigCreated(penalty);
        return penalty;
    }

    private TariffResponse mapToResponse(Tariff tariff) {
        List<TariffTierResponse> tiers = tariff.getTiers().stream()
                .map(t -> new TariffTierResponse(
                        t.getId(),
                        t.getTariff().getId(),
                        t.getMinUnits(),
                        t.getMaxUnits(),
                        t.getPricePerUnit()
                )).collect(Collectors.toList());

        return new TariffResponse(
                tariff.getId(),
                tariff.getMeterType().name(),
                tariff.getTariffType().name(),
                tariff.getUnitPrice(),
                tariff.getEffectiveDate(),
                tariff.getVersion(),
                tariff.getStatus().name(),
                tariff.getDescription(),
                tiers,
                tariff.getCreatedAt(),
                tariff.getUpdatedAt()
        );
    }

    /**
     * Safely retrieves the most recent active tariff for a meter type.
     * Logs a warning if multiple active tariffs are detected in the database.
     */
    public Tariff getActiveTariff(Meter.MeterType meterType) {
        List<Tariff> allActive = tariffRepository.findAllByMeterTypeAndStatus(meterType, Tariff.TariffStatus.ACTIVE);
        if (allActive.size() > 1) {
            logger.warn("Multiple active tariffs found for meter type {}: {} records. Using the most recent one.",
                    meterType, allActive.size());
        }

        return tariffRepository.findFirstByMeterTypeAndStatusOrderByEffectiveDateDesc(meterType, Tariff.TariffStatus.ACTIVE)
                .orElseThrow(() -> new BusinessRuleException("No active tariff found for meter type: " + meterType));
    }

    /**
     * Safely retrieves the most recent active service charge for a meter type.
     * Logs a warning if multiple active charges are detected.
     */
    public ServiceCharge getActiveServiceCharge(Meter.MeterType meterType) {
        List<ServiceCharge> allActive = serviceChargeRepository.findAllByMeterTypeAndStatus(meterType, ServiceCharge.ChargeStatus.ACTIVE);
        if (allActive.size() > 1) {
            logger.warn("Multiple active service charges found for meter type {}: {} records. Using the most recent one.",
                    meterType, allActive.size());
        }

        return serviceChargeRepository.findFirstByMeterTypeAndStatusOrderByEffectiveDateDesc(meterType, ServiceCharge.ChargeStatus.ACTIVE)
                .orElseThrow(() -> new BusinessRuleException("No active service charge found for meter type: " + meterType));
    }

    /**
     * Safely retrieves the most recent active tax configuration.
     * Logs a warning if multiple active tax configs are detected.
     */
    public TaxConfig getActiveTaxConfig() {
        List<TaxConfig> allActive = taxConfigRepository.findAllByStatus(TaxConfig.TaxStatus.ACTIVE);
        if (allActive.size() > 1) {
            logger.warn("Multiple active tax configs found: {} records. Using the most recent one.", allActive.size());
        }

        return taxConfigRepository.findFirstByStatusOrderByEffectiveDateDesc(TaxConfig.TaxStatus.ACTIVE)
                .orElseThrow(() -> new BusinessRuleException("No active tax configuration found."));
    }
}
