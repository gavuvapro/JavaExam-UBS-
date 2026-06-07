package com.utilitybilling.repository;

import com.utilitybilling.entity.NotificationLog;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

/**
 * JPA repository for NotificationLog entity lookups by customer and notification type.
 */
@Repository
public interface NotificationLogRepository extends JpaRepository<NotificationLog, UUID> {
    List<NotificationLog> findByCustomerId(UUID customerId);
    List<NotificationLog> findByNotificationType(NotificationLog.NotificationType notificationType);
    List<NotificationLog> findByRelatedEntityType(String relatedEntityType);
    List<NotificationLog> findByRelatedEntityId(UUID relatedEntityId);
    List<NotificationLog> findByCustomerIdAndNotificationType(UUID customerId, NotificationLog.NotificationType notificationType);
}
