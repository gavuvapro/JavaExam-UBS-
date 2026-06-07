ALTER TABLE notification_logs
    ADD COLUMN IF NOT EXISTS related_entity_id UUID,
    ADD COLUMN IF NOT EXISTS related_entity_type VARCHAR(255);
