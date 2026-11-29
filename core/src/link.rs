//! The Link card of `spec/entry-format.md`: what an Entry holds about its first link.

use minicbor::Decoder;
use minicbor::data::Type;

use crate::Error;
use crate::cbor::{self, WriteResult, Writer};

const CARD_LEN: u64 = 4;
const REMOVED_LEN: u64 = 1;

/// What an Entry holds about its first link: its Link card, or that the user removed the card.
#[derive(Clone, PartialEq, Eq, Debug)]
pub enum Link {
    /// The Link card for the link.
    Card(LinkCard),
    /// The user removed the card for this link, so none is taken for it again.
    Removed {
        /// The link, as written in the Entry's text.
        url: String,
    },
}

/// The page a link leads to, as the phone took it once: its title, its site's name, and a small
/// picture.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct LinkCard {
    /// The link, as written in the Entry's text.
    pub url: String,
    /// The page's title. Never empty.
    pub title: String,
    /// The site's name, which may be its domain. It may be empty.
    pub site: String,
    /// The picture's bytes, a JPEG without metadata, or `None` when the page has none.
    pub picture: Option<Vec<u8>>,
}

impl Link {
    /// The link the card is, or was, for.
    pub fn url(&self) -> &str {
        match self {
            Link::Card(card) => &card.url,
            Link::Removed { url } => url,
        }
    }

    /// Whether a writer may store it: the link is not empty, nor a card's title.
    pub(crate) fn is_valid(&self) -> bool {
        !self.url().is_empty()
            && match self {
                Link::Card(card) => !card.title.is_empty(),
                Link::Removed { .. } => true,
            }
    }

    pub(crate) fn write(&self, w: &mut Writer) -> WriteResult {
        match self {
            Link::Card(card) => {
                w.array(CARD_LEN)?
                    .str(&card.url)?
                    .str(&card.title)?
                    .str(&card.site)?;
                match &card.picture {
                    Some(picture) => w.bytes(picture)?,
                    None => w.null()?,
                };
            }
            Link::Removed { url } => {
                w.array(REMOVED_LEN)?.str(url)?;
            }
        }
        Ok(())
    }

    pub(crate) fn read(d: &mut Decoder<'_>) -> Result<Link, Error> {
        let link = match cbor::array(d)? {
            CARD_LEN => {
                let url = cbor::text(d)?.to_owned();
                let title = cbor::text(d)?.to_owned();
                let site = cbor::text(d)?.to_owned();
                let picture = if d.datatype().map_err(|_| Error::Malformed)? == Type::Null {
                    d.null().map_err(|_| Error::Malformed)?;
                    None
                } else {
                    Some(cbor::bytes(d)?.to_vec())
                };
                Link::Card(LinkCard {
                    url,
                    title,
                    site,
                    picture,
                })
            }
            REMOVED_LEN => Link::Removed {
                url: cbor::text(d)?.to_owned(),
            },
            _ => return Err(Error::Malformed),
        };
        if link.is_valid() {
            Ok(link)
        } else {
            Err(Error::Malformed)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn round_trip(link: &Link) -> Result<Link, Error> {
        let bytes = cbor::encode(|w| link.write(w));
        let mut d = Decoder::new(&bytes);
        let read = Link::read(&mut d)?;
        cbor::finish(&d, &bytes)?;
        Ok(read)
    }

    fn card(picture: Option<Vec<u8>>) -> Link {
        Link::Card(LinkCard {
            url: "https://example.com/a".to_owned(),
            title: "A page".to_owned(),
            site: "Example".to_owned(),
            picture,
        })
    }

    #[test]
    fn round_trips_every_shape() {
        for link in [
            card(Some(vec![0xff, 0xd8, 0xff])),
            card(None),
            Link::Removed {
                url: "http://example.com".to_owned(),
            },
        ] {
            assert_eq!(round_trip(&link), Ok(link));
        }
    }

    #[test]
    fn rejects_an_empty_link_or_title() {
        let removed = Link::Removed { url: String::new() };
        let Link::Card(mut untitled) = card(None) else {
            unreachable!()
        };
        untitled.title.clear();

        assert_eq!(round_trip(&removed), Err(Error::Malformed));
        assert_eq!(round_trip(&Link::Card(untitled)), Err(Error::Malformed));
    }

    #[test]
    fn rejects_other_lengths() {
        let bytes = cbor::encode(|w| {
            w.array(2)?.str("https://example.com")?.str("A page")?;
            Ok(())
        });

        assert_eq!(Link::read(&mut Decoder::new(&bytes)), Err(Error::Malformed));
    }
}
