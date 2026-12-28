-- migrate:up
-- A deleted account keeps its row, because orders point to it, but no personal data: the CHECK does not let a
-- deleted user keep a name, a login or a password.
ALTER TABLE users ADD COLUMN deleted_at timestamptz;
ALTER TABLE users ALTER COLUMN name DROP NOT NULL;
ALTER TABLE users ADD CONSTRAINT users_deleted_without_personal_data CHECK (
  (deleted_at IS NULL AND name IS NOT NULL)
  OR (deleted_at IS NOT NULL AND name IS NULL AND login IS NULL AND password_hash IS NULL)
);

-- NULL once the owner has deleted the account; the species and the size stay for the center's records.
ALTER TABLE pets ALTER COLUMN name DROP NOT NULL;

-- migrate:down
UPDATE pets SET name = '' WHERE name IS NULL;
ALTER TABLE pets ALTER COLUMN name SET NOT NULL;
ALTER TABLE users DROP CONSTRAINT users_deleted_without_personal_data;
UPDATE users SET name = '' WHERE name IS NULL;
ALTER TABLE users ALTER COLUMN name SET NOT NULL;
ALTER TABLE users DROP COLUMN deleted_at;
