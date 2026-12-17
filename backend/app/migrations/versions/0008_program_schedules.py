"""Allow multiple free-form program schedule entries.

Revision ID: 0008_program_schedules
Revises: 0007_programs
Create Date: 2026-12-17
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = "0008_program_schedules"
down_revision: Union[str, None] = "0007_programs"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "programs",
        sa.Column(
            "schedules",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'[]'::jsonb"),
            nullable=False,
        ),
    )
    op.execute(
        """
        UPDATE programs
        SET schedules = jsonb_build_array(
            (CASE day_of_week
                WHEN 'monday' THEN 'Lundi'
                WHEN 'tuesday' THEN 'Mardi'
                WHEN 'wednesday' THEN 'Mercredi'
                WHEN 'thursday' THEN 'Jeudi'
                WHEN 'friday' THEN 'Vendredi'
                WHEN 'saturday' THEN 'Samedi'
                WHEN 'sunday' THEN 'Dimanche'
                ELSE day_of_week
            END) || ' à ' || to_char(start_time, 'HH24:MI')
        )
        """
    )
    op.drop_column("programs", "day_of_week")
    op.drop_column("programs", "start_time")


def downgrade() -> None:
    op.add_column(
        "programs",
        sa.Column("day_of_week", sa.String(length=9), server_default="monday", nullable=False),
    )
    op.add_column(
        "programs",
        sa.Column("start_time", sa.Time(), server_default=sa.text("'20:00:00'"), nullable=False),
    )
    op.drop_column("programs", "schedules")
