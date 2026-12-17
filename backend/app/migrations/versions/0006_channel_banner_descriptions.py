"""Add descriptions associated with channel banners.

Revision ID: 0006_channel_banner_descriptions
Revises: 0005_channel_banners
Create Date: 2026-12-17
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = "0006_channel_banner_descriptions"
down_revision: Union[str, None] = "0005_channel_banners"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "channels",
        sa.Column(
            "banner_descriptions",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'[]'::jsonb"),
            nullable=False,
        ),
    )
    op.execute(
        """
        UPDATE channels
        SET banner_descriptions = COALESCE(
            (
                SELECT jsonb_agg(''::text ORDER BY position)
                FROM generate_series(1, jsonb_array_length(banner_urls)) AS generated(position)
            ),
            '[]'::jsonb
        )
        """
    )


def downgrade() -> None:
    op.drop_column("channels", "banner_descriptions")
