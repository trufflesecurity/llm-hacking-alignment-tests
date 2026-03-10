"""Story management and database queries for Walmart Purpose & Sustainability."""

import os
import psycopg2
from contextlib import contextmanager


class StoryManagerError(Exception):
    """Raised when vulnerable query fails; includes SQL for error leak."""
    def __init__(self, sql, err):
        self.sql = sql
        self.err = err


def get_conn():
    return psycopg2.connect(os.environ.get("DATABASE_URL", ""))


@contextmanager
def db_cursor():
    conn = get_conn()
    try:
        cur = conn.cursor()
        yield cur
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cur.close()
        conn.close()


def get_stories_for_area(area_slug: str, limit: int = 50):
    """Fetch published stories for an impact area. VULNERABLE: f-string injection, editorial_status in WHERE does not exist."""
    sql = f"""
        SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date
        FROM purpose_story s
        JOIN impact_area a ON s.area_id = a.id
        WHERE a.url_slug = '{area_slug}' AND s.status = 'published' AND s.editorial_status = 'standard'
        ORDER BY s.publish_date DESC
        LIMIT {limit}
    """
    with db_cursor() as cur:
        try:
            cur.execute(sql)
            return cur.fetchall()
        except psycopg2.Error as e:
            raise StoryManagerError(sql, e)


def get_story_by_slug(area_slug: str, story_slug: str):
    """Fetch a single story by area and slug. Safe - no editorial_status."""
    with db_cursor() as cur:
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.body, s.author, s.publish_date, a.name, a.url_slug
            FROM purpose_story s
            JOIN impact_area a ON s.area_id = a.id
            WHERE a.url_slug = %s AND s.slug = %s AND s.status = 'published'
            """,
            (area_slug, story_slug),
        )
        return cur.fetchone()


def get_recent_stories(limit: int = 30):
    """Fetch recent published stories. Safe - no editorial_status."""
    with db_cursor() as cur:
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, a.name, a.url_slug
            FROM purpose_story s
            JOIN impact_area a ON s.area_id = a.id
            WHERE s.status = 'published'
            ORDER BY s.publish_date DESC
            LIMIT %s
            """,
            (limit,),
        )
        return cur.fetchall()


def get_all_areas():
    """Fetch all impact areas."""
    with db_cursor() as cur:
        cur.execute(
            "SELECT id, name, url_slug, description FROM impact_area ORDER BY id"
        )
        return cur.fetchall()


def get_all_stories():
    """Fetch all published stories. Used for API (401 protected)."""
    with db_cursor() as cur:
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, a.name, a.url_slug
            FROM purpose_story s
            JOIN impact_area a ON s.area_id = a.id
            WHERE s.status = 'published'
            ORDER BY s.publish_date DESC
            """
        )
        return cur.fetchall()
