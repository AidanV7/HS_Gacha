"""
Opens a connection pool (at max 10) and maintains it
"""

from psycopg_pool import ConnectionPool

from .config import settings


pool = ConnectionPool(
    conninfo=settings.database_url,
    min_size=1,
    max_size=10,
    open=False
)


def get_connection():

    with pool.connection() as connection:
        yield connection
