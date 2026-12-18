"""Allow playback sessions for signed-out viewers.

Revision ID: 0009_anonymous_playback
Revises: 0008_program_schedules
Create Date: 2026-12-18
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = "0009_anonymous_playback"
down_revision: Union[str, None] = "0008_program_schedules"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "watch_sessions",
        sa.Column("guest_id", postgresql.UUID(as_uuid=True), nullable=True),
    )
    op.alter_column(
        "watch_sessions",
        "user_id",
        existing_type=postgresql.UUID(as_uuid=True),
        nullable=True,
    )
    op.create_index("ix_watch_sessions_guest_id", "watch_sessions", ["guest_id"])
    op.create_check_constraint(
        "ck_watch_sessions_single_owner",
        "watch_sessions",
        "num_nonnulls(user_id, guest_id) >= 1",
    )


def downgrade() -> None:
    op.drop_constraint(
        "ck_watch_sessions_single_owner", "watch_sessions", type_="check"
    )
    op.execute("DELETE FROM watch_sessions WHERE user_id IS NULL")
    op.drop_index("ix_watch_sessions_guest_id", table_name="watch_sessions")
    op.drop_column("watch_sessions", "guest_id")
    op.alter_column(
        "watch_sessions",
        "user_id",
        existing_type=postgresql.UUID(as_uuid=True),
        nullable=False,
    )
