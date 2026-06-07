package com.utilitybilling.repository;

import com.utilitybilling.entity.TaxConfig;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * JPA repository for TaxConfig entity.
 * Uses findFirstBy... with ordering to safely return the most recent active tax config,
 * preventing NonUniqueResultException when multiple active tax configs exist.
 */
@Repository
public interface TaxConfigRepository extends JpaRepository<TaxConfig, UUID> {

    /**
     * Returns the most recent active tax config by effective date. Uses LIMIT 1
     * to avoid NonUniqueResultException when multiple active tax configs exist.
     */
    Optional<TaxConfig> findFirstByStatusOrderByEffectiveDateDesc(TaxConfig.TaxStatus status);

    /**
     * Returns all active tax configs. Useful for detecting duplicates.
     */
    List<TaxConfig> findAllByStatus(TaxConfig.TaxStatus status);
}
