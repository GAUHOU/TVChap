"""Add users, subscriptions, and playback sessions.

Revision ID: 0002_identity_playback
Revises: 0001_catalog
Create Date: 2026-12-14
"""
from typing import Sequence, Union
from uuid import uuid4

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = "0002_identity_playback"
down_revision: Union[str, None] = "0001_catalog"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    user_role = postgresql.ENUM("USER", "ADMIN", "SUPERADMIN", name="user_role")
    subscription_status = postgresql.ENUM(
        "PENDING", "ACTIVE", "EXPIRED", "CANCELLED", name="subscription_status"
    )
    op.create_table(
        "users",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("email", sa.String(length=320), nullable=False),
        sa.Column("phone_number", sa.String(length=32), nullable=True),
        sa.Column("display_name", sa.String(length=120), nullable=True),
        sa.Column("password_hash", sa.String(length=255), nullable=False),
        sa.Column("role", user_role, nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_users_email", "users", ["email"], unique=True)
    op.create_index("ix_users_phone_number", "users", ["phone_number"], unique=True)

    op.create_table(
        "auth_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("refresh_token_hash", sa.String(length=64), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_auth_sessions_user_id", "auth_sessions", ["user_id"], unique=False)
    op.create_index("ix_auth_sessions_refresh_token_hash", "auth_sessions", ["refresh_token_hash"], unique=True)

    op.create_table(
        "subscription_plans",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("name", sa.String(length=100), nullable=False),
        sa.Column("slug", sa.String(length=120), nullable=False),
        sa.Column("duration_seconds", sa.Integer(), nullable=False),
        sa.Column("price_amount", sa.Integer(), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("sort_order", sa.Integer(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_subscription_plans_slug", "subscription_plans", ["slug"], unique=True)

    op.create_table(
        "subscriptions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("plan_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("status", subscription_status, nullable=False),
        sa.Column("starts_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["plan_id"], ["subscription_plans.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_subscriptions_user_id", "subscriptions", ["user_id"], unique=False)

    op.create_table(
        "watch_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("channel_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("access_type", sa.String(length=16), nullable=False),
        sa.Column("requested_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(["channel_id"], ["channels.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="RESTRICT"),
        sa.CheckConstraint("access_type IN ('free', 'subscription', 'trial')", name="ck_watch_sessions_access_type"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_watch_sessions_user_id", "watch_sessions", ["user_id"], unique=False)
    op.create_index("ix_watch_sessions_channel_id", "watch_sessions", ["channel_id"], unique=False)

    plans = [
        ("Mini", "mini", 2 * 60 * 60, 50, 1),
        ("Découverte", "decouverte", 4 * 60 * 60, 100, 2),
        ("Journalier", "journalier", 24 * 60 * 60, 200, 3),
        ("Hebdomadaire", "hebdomadaire", 7 * 24 * 60 * 60, 500, 4),
        ("Mensuel", "mensuel", 30 * 24 * 60 * 60, 1500, 5),
        ("Trimestriel", "trimestriel", 90 * 24 * 60 * 60, 4000, 6),
        ("Semestriel", "semestriel", 180 * 24 * 60 * 60, 7000, 7),
        ("Annuel", "annuel", 365 * 24 * 60 * 60, 12000, 8),
    ]
    op.bulk_insert(
        sa.table(
            "subscription_plans",
            sa.column("id", postgresql.UUID(as_uuid=True)),
            sa.column("name", sa.String),
            sa.column("slug", sa.String),
            sa.column("duration_seconds", sa.Integer),
            sa.column("price_amount", sa.Integer),
            sa.column("currency", sa.String),
            sa.column("is_active", sa.Boolean),
            sa.column("sort_order", sa.Integer),
        ),
        [
            {
                "id": uuid4(),
                "name": name,
                "slug": slug,
                "duration_seconds": duration,
                "price_amount": amount,
                "currency": "XOF",
                "is_active": True,
                "sort_order": order,
            }
            for name, slug, duration, amount, order in plans
        ],
    )
    categories = [
        ("Généralistes", "generalistes", 1),
        ("Actualités", "actualites", 2),
        ("Sports", "sports", 3),
        ("Films et séries", "films-series", 4),
        ("Divertissement", "divertissement", 5),
        ("Musique", "musique", 6),
        ("Religions", "religions", 7),
        ("Éducation", "education", 8),
        ("Économie", "economie", 9),
        ("Enfants", "enfants", 10),
        ("Culture", "culture", 11),
        ("Cuisine", "cuisine", 12),
    ]
    op.bulk_insert(
        sa.table(
            "categories",
            sa.column("id", postgresql.UUID(as_uuid=True)),
            sa.column("name", sa.String),
            sa.column("slug", sa.String),
            sa.column("sort_order", sa.Integer),
            sa.column("is_active", sa.Boolean),
        ),
        [
            {"id": uuid4(), "name": name, "slug": slug, "sort_order": order, "is_active": True}
            for name, slug, order in categories
        ],
    )


def downgrade() -> None:
    op.drop_index("ix_watch_sessions_channel_id", table_name="watch_sessions")
    op.drop_index("ix_watch_sessions_user_id", table_name="watch_sessions")
    op.drop_table("watch_sessions")
    op.drop_index("ix_subscriptions_user_id", table_name="subscriptions")
    op.drop_table("subscriptions")
    op.drop_index("ix_subscription_plans_slug", table_name="subscription_plans")
    op.drop_table("subscription_plans")
    op.drop_index("ix_auth_sessions_refresh_token_hash", table_name="auth_sessions")
    op.drop_index("ix_auth_sessions_user_id", table_name="auth_sessions")
    op.drop_table("auth_sessions")
    op.drop_index("ix_users_phone_number", table_name="users")
    op.drop_index("ix_users_email", table_name="users")
    op.drop_table("users")
    postgresql.ENUM(name="subscription_status").drop(op.get_bind(), checkfirst=True)
    postgresql.ENUM(name="user_role").drop(op.get_bind(), checkfirst=True)
