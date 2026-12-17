"""Add user profile preferences and deletion request timestamp.

Revision ID: 0004_user_profile_preferences
Revises: 0003_platform_features
Create Date: 2026-12-16
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "0004_user_profile_preferences"
down_revision: Union[str, None] = "0003_platform_features"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "users",
        sa.Column("preferred_language", sa.String(length=8), server_default="fr", nullable=False),
    )
    op.add_column(
        "users",
        sa.Column("deletion_requested_at", sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("users", "deletion_requested_at")
    op.drop_column("users", "preferred_language")
