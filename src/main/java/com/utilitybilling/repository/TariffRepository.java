package com.utilitybilling.repository;

import com.utilitybilling.entity.Meter;
import com.utilitybilling.entity.Tariff;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * JPA repository for Tariff entity. Supports version tracking and active tariff lookup per meter type.
 * Uses findFirstBy... with ordering to safely handle cases where multiple active tariffs may exist.
 */
@Repository
public interface TariffRepository extends JpaRepository<Tariff, UUID> {

    @Query("SELECT MAX(t.version) FROM Tariff t WHERE t.meterType = :meterType")
    Optional<Integer> findMaxVersionByMeterType(@Param("meterType") Meter.MeterType meterType);

    /**
     * Returns the most recent active tariff by effective date. Uses LIMIT 1 to avoid
     * NonUniqueResultException when multiple active tariffs exist for the same meter type.
     */
    Optional<Tariff> findFirstByMeterTypeAndStatusOrderByEffectiveDateDesc(Meter.MeterType meterType, Tariff.TariffStatus status);

    /**
     * Returns all active tariffs for a meter type. Useful for detecting duplicates and logging warnings.
     */
    List<Tariff> findAllByMeterTypeAndStatus(Meter.MeterType meterType, Tariff.TariffStatus status);

    boolean existsByMeterTypeAndStatus(Meter.MeterType meterType, Tariff.TariffStatus status);
}
