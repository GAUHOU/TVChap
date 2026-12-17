import asyncio
from getpass import getpass

from sqlalchemy import func, select

from app.core.security import hash_password
from app.db.session import SessionFactory
from app.models.identity import User, UserRole


async def create_first_superadmin() -> None:
    async with SessionFactory() as session:
        existing = await session.scalar(
            select(func.count(User.id)).where(User.role == UserRole.SUPERADMIN, User.is_active.is_(True))
        )
        if existing:
            raise SystemExit("An active superadmin already exists. Use the admin management workflow.")

        email = input("Superadmin email: ").strip().lower()
        password = getpass("Password (12 characters minimum): ")
        confirmation = getpass("Confirm password: ")
        if len(password) < 12:
            raise SystemExit("Password must contain at least 12 characters.")
        if password != confirmation:
            raise SystemExit("Passwords do not match.")
        if not email or "@" not in email:
            raise SystemExit("A valid email address is required.")
        duplicate = await session.scalar(select(User.id).where(User.email == email))
        if duplicate:
            raise SystemExit("An account with this email already exists.")

        session.add(
            User(
                email=email,
                password_hash=hash_password(password),
                role=UserRole.SUPERADMIN,
                is_active=True,
            )
        )
        await session.commit()
        print("Initial superadmin created.")


if __name__ == "__main__":
    asyncio.run(create_first_superadmin())
