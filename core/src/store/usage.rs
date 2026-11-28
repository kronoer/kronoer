//! Storage use: how much Kronoer keeps on the device, in three parts. Everything is measured from
//! file sizes and the index, without opening a blob.

use std::fs;
use std::path::Path;

use rusqlite::Connection;

use super::{NOT_IN_TRASH, Result, Store, lock};
use crate::{Id, ImageVariant};

/// How many bytes Kronoer keeps on the device: its database and its Image files, not the app
/// itself. Locked Books count like any other, with no part of their own.
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub struct StorageUse {
    /// The Image files of Entries and the Covers of Books not in the Trash, full size and
    /// thumbnails.
    pub photos: u64,
    /// The database files, write-ahead log included, less what the Trash holds of them: Books,
    /// Entries, and the search index.
    pub writing: u64,
    /// What is in the Trash: the blobs and records of its Books and Entries, and their Image files.
    pub trash: u64,
}

impl StorageUse {
    /// Every part together.
    pub fn total(&self) -> u64 {
        self.photos + self.writing + self.trash
    }
}

/// The condition on an Entry `e` that it is in the Trash, on its own or with its Book.
const IN_TRASH: &str = "(EXISTS (SELECT 1 FROM entry_trash x WHERE x.entry_id = e.id)
    OR EXISTS (SELECT 1 FROM book_trash y WHERE y.book_id = e.book_id))";

impl Store {
    /// How much Kronoer keeps on the device, as [`StorageUse`].
    ///
    /// The database's share of the Trash is the length of its Books' records and Entries' blobs,
    /// with their Star and Lock records; what the index holds for them stays in writing.
    pub fn storage_use(&self) -> Result<StorageUse> {
        let inner = lock(&self.inner);
        let conn = &inner.conn;
        let kept = image_ids(
            conn,
            &format!(
                "SELECT i.image_id FROM entry_image i JOIN entry e ON e.id = i.entry_id
                 WHERE {NOT_IN_TRASH}
                 UNION ALL SELECT cover_id FROM book b WHERE cover_id IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM book_trash y WHERE y.book_id = b.id)"
            ),
        )?;
        let trashed = image_ids(
            conn,
            &format!(
                "SELECT i.image_id FROM entry_image i JOIN entry e ON e.id = i.entry_id
                 WHERE {IN_TRASH}
                 UNION ALL SELECT cover_id FROM book b WHERE cover_id IS NOT NULL
                 AND EXISTS (SELECT 1 FROM book_trash y WHERE y.book_id = b.id)"
            ),
        )?;
        let trashed_rows: i64 = conn.query_row(
            &format!(
                "SELECT
                   (SELECT coalesce(sum(length(e.blob)), 0) FROM entry e WHERE {IN_TRASH})
                 + (SELECT coalesce(sum(length(s.record)), 0) FROM star s
                    JOIN entry e ON e.id = s.entry_id WHERE {IN_TRASH})
                 + (SELECT coalesce(sum(length(b.record)), 0) FROM book b
                    JOIN book_trash y ON y.book_id = b.id)
                 + (SELECT coalesce(sum(length(l.record)), 0) FROM book_lock l
                    JOIN book_trash y ON y.book_id = l.book_id)"
            ),
            [],
            |row| row.get(0),
        )?;
        let database = database_size(conn);
        let trashed_rows = trashed_rows as u64;
        Ok(StorageUse {
            photos: self.image_size(&kept),
            writing: database.saturating_sub(trashed_rows),
            trash: self.image_size(&trashed) + trashed_rows.min(database),
        })
    }

    /// The bytes of both files of each Image in `ids`. A file that is missing counts as none.
    fn image_size(&self, ids: &[Id]) -> u64 {
        ids.iter()
            .flat_map(|&id| {
                [ImageVariant::Full, ImageVariant::Thumbnail].map(|v| self.files.path(id, v))
            })
            .map(|path| file_size(&path))
            .sum()
    }
}

fn image_ids(conn: &Connection, sql: &str) -> Result<Vec<Id>> {
    Ok(conn
        .prepare(sql)?
        .query_map([], |row| row.get(0))?
        .collect::<rusqlite::Result<_>>()?)
}

/// The bytes of the database file with its write-ahead log and shared-memory index.
fn database_size(conn: &Connection) -> u64 {
    let Some(path) = conn.path().filter(|path| !path.is_empty()) else {
        return 0;
    };
    ["", "-wal", "-shm"]
        .iter()
        .map(|suffix| file_size(Path::new(&format!("{path}{suffix}"))))
        .sum()
}

fn file_size(path: &Path) -> u64 {
    fs::metadata(path).map(|m| m.len()).unwrap_or(0)
}
