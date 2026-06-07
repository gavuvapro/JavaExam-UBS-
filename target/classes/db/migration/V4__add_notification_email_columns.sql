ALTER TABLE notification_logs
    ADD COLUMN IF NOT EXISTS email_recipient VARCHAR(255),
    ADD COLUMN IF NOT EXISTS email_subject VARCHAR(500);
