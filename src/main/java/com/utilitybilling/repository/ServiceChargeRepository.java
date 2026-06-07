package com.utilitybilling.repository;

import com.utilitybilling.entity.Meter;
import com.utilitybilling.entity.ServiceCharge;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * JPA repository for ServiceCharge entity.
 * Uses findFirstBy... with ordering to safely return the most recent active charge,
 * preventing NonUniqueResultException when multiple active records exist.
 */
@Repository
public interface ServiceChargeRepository extends JpaRepository<ServiceCharge, UUID> {

    /**
     * Returns the most recent active service charge by effective date. Uses LIMIT 1
     * to avoid NonUniqueResultException when multiple active charges exist.
     */
    Optional<ServiceCharge> findFirstByMeterTypeAndStatusOrderByEffectiveDateDesc(Meter.MeterType meterType, ServiceCharge.ChargeStatus status);

    /**
     * Returns all active service charges for a meter type. Useful for detecting duplicates.
     */
    List<ServiceCharge> findAllByMeterTypeAndStatus(Meter.MeterType meterType, ServiceCharge.ChargeStatus status);
}
