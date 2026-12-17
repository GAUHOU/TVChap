import asyncio

from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.db.session import engine


async def wait_for_database() -> None:
    for attempt in range(30):
        try:
            async with engine.connect() as connection:
                await connection.execute(text("SELECT 1"))
            await engine.dispose()
            return
        except SQLAlchemyError:
            if attempt == 29:
                raise
            await asyncio.sleep(2)


if __name__ == "__main__":
    asyncio.run(wait_for_database())
