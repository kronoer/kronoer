-- Schema version 2. Never change it once it has shipped; add a new migration.

-- Search also finds an Entry by its Link card's title and site name, in their own column, so
-- `text` still holds the Entry's text alone. FTS5 cannot add a column, so the index is made
-- again with the same tokenizer; no Entry had a Link card before this version.
CREATE VIRTUAL TABLE entry_search_new USING fts5 (
    text,
    link,
    tokenize = 'unicode61 remove_diacritics 2',
    prefix = '2 3'
);
INSERT INTO entry_search_new (rowid, text, link) SELECT rowid, text, '' FROM entry_search;
DROP TABLE entry_search;
ALTER TABLE entry_search_new RENAME TO entry_search;
