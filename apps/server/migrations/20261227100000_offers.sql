-- migrate:up
-- The slug is the public address of the offer (/usluge/<slug>), so it can only hold what an address can.
CREATE TABLE offers (
  slug text PRIMARY KEY CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  service text NOT NULL CHECK (service IN ('boarding', 'grooming', 'vet_checkup', 'walk')),
  name text NOT NULL,
  description text NOT NULL,
  price_in_dinars int NOT NULL CHECK (price_in_dinars > 0)
);

-- migrate:down
DROP TABLE offers;
