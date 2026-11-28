"""Generate sitemap.xml and robots.txt from the database.

Reference implementation of the week 4 day 3 deliverable.

Why generate rather than hand-write:
  * a sitemap listing URLs that 404 or redirect teaches Google your sitemap is
    unreliable, and a hand-written one drifts the first time a slug changes
  * lastmod comes from the data, so it is true rather than guessed
  * a neighborhood with no listings should NOT get a URL promising listings,
    and only the database knows which those are

Run it:
    python cove/scripts/build_sitemap.py --print     # stdout, write nothing
    python cove/scripts/build_sitemap.py
"""

import argparse
import os
import pathlib
import xml.etree.ElementTree as ET

import psycopg

WEB = pathlib.Path(__file__).resolve().parent.parent / "web"
BASE = "https://findacove.com"

# Static pages, in the order a visitor would meet them.
STATIC_PATHS = ["/", "/neighborhood", "/homes", "/quiz"]

# A neighborhood needs this many listed homes before it gets its own URL.
# Submitting a URL for a neighborhood with nothing on it is asking Google to
# index a page whose own content says "nothing here", which is how you earn a
# soft 404.
MIN_HOMES_FOR_URL = 1


def fetch_lastmod_and_hoods(conn):
    """(lastmod date, [(slug, homes), ...]) straight from the database."""
    with conn.cursor() as cur:
        cur.execute("select max(updated_at)::date from public.rental_listings")
        lastmod = cur.fetchone()[0]

        cur.execute(
            """
            select slug, homes
            from public.neighborhood_stats
            where homes >= %s
            order by homes desc, slug
            """,
            (MIN_HOMES_FOR_URL,),
        )
        hoods = cur.fetchall()

    return lastmod, hoods


def build_sitemap(lastmod, hoods):
    """A sitemap with one entry per static page plus one per populated hood."""
    urlset = ET.Element("urlset",
                        xmlns="http://www.sitemaps.org/schemas/sitemap/0.9")

    def add(loc, mod):
        url = ET.SubElement(urlset, "url")
        ET.SubElement(url, "loc").text = loc
        if mod:
            ET.SubElement(url, "lastmod").text = str(mod)

    for path in STATIC_PATHS:
        add(BASE.rstrip("/") + path, lastmod)

    # One URL per neighborhood that actually has homes. These are anchors on
    # the neighborhood page today; the day each gets its own page, this loop
    # does not change.
    for slug, _homes in hoods:
        add(f"{BASE.rstrip('/')}/neighborhood#{slug}", lastmod)

    ET.indent(urlset, space="  ")
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            + ET.tostring(urlset, encoding="unicode") + "\n")


def build_robots():
    """robots.txt. Controls CRAWLING, not indexing. That distinction matters.

    A disallowed URL with links pointing at it can still appear in results,
    with no description. To keep a page OUT of the index you need a noindex
    tag, which means the bot has to be allowed to crawl it to see the tag.
    Blocking and noindexing the same page is self-defeating.
    """
    return "\n".join([
        "User-agent: *",
        "Allow: /",
        "",
        "# Nothing under /api/ is a page a person should land on.",
        "Disallow: /api/",
        "",
        f"Sitemap: {BASE.rstrip('/')}/sitemap.xml",
        "",
    ])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--print", dest="to_stdout", action="store_true",
                        help="print to stdout, write nothing")
    args = parser.parse_args()

    db_url = os.environ.get("COVE_LOCAL_DB_URL")
    if not db_url:
        raise SystemExit("COVE_LOCAL_DB_URL is not set. Copy .env.example to .env.")

    with psycopg.connect(db_url) as conn:
        lastmod, hoods = fetch_lastmod_and_hoods(conn)

    sitemap = build_sitemap(lastmod, hoods)
    robots = build_robots()

    print(f"lastmod from the data: {lastmod}")
    print(f"{len(STATIC_PATHS)} static pages + {len(hoods)} neighborhoods "
          f"with at least {MIN_HOMES_FOR_URL} home "
          f"= {len(STATIC_PATHS) + len(hoods)} URLs")

    if args.to_stdout:
        print()
        print(sitemap)
        print(robots)
        print("--print: nothing written")
        return

    (WEB / "sitemap.xml").write_text(sitemap)
    (WEB / "robots.txt").write_text(robots)
    print(f"wrote {WEB / 'sitemap.xml'} and {WEB / 'robots.txt'}")


if __name__ == "__main__":
    main()
