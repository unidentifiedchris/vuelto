CREATE TABLE movements (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    account_id INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    request_id TEXT NOT NULL,
    kind TEXT NOT NULL CHECK (kind IN ('expense', 'income')),
    currency TEXT NOT NULL CHECK (currency IN ('VES', 'USD')),
    amount_minor INTEGER NOT NULL CHECK (amount_minor BETWEEN 1 AND 99999999999),
    category TEXT NOT NULL,
    entry_date TEXT NOT NULL,
    note TEXT NOT NULL,
    payment TEXT,
    UNIQUE(account_id, request_id)
);
CREATE INDEX movements_by_date ON movements(account_id, entry_date DESC, id DESC);
CREATE INDEX movements_by_currency ON movements(account_id, currency, entry_date);
CREATE TABLE movement_requests (
    account_id INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    request_id TEXT NOT NULL,
    result TEXT NOT NULL,
    PRIMARY KEY (account_id, request_id)
);
