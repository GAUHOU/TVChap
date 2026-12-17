"""Add platform, streaming, payment, and user activity tables.

Revision ID: 0003_platform_features
Revises: 0002_identity_playback
Create Date: 2026-12-14
"""
from typing import Sequence, Union
from uuid import uuid4

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = "0003_platform_features"
down_revision: Union[str, None] = "0002_identity_playback"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    payment_status = postgresql.ENUM(
        "PENDING", "SUCCEEDED", "FAILED", "CANCELLED", "REFUNDED", name="payment_status"
    )
    user_role = postgresql.ENUM(name="user_role", create_type=False)

    op.add_column("countries", sa.Column("currency", sa.String(length=3), server_default="XOF", nullable=False))
    op.add_column("countries", sa.Column("timezone", sa.String(length=64), server_default="UTC", nullable=False))
    op.add_column(
        "countries",
        sa.Column("languages", postgresql.JSONB(astext_type=sa.Text()), server_default=sa.text("'[]'::jsonb"), nullable=False),
    )
    op.add_column("countries", sa.Column("sort_order", sa.Integer(), server_default="0", nullable=False))
    op.add_column("users", sa.Column("avatar_url", sa.String(length=500), nullable=True))
    op.add_column("users", sa.Column("preferred_country_id", postgresql.UUID(as_uuid=True), nullable=True))
    op.add_column("users", sa.Column("email_verified_at", sa.DateTime(timezone=True), nullable=True))
    op.add_column("users", sa.Column("password_changed_at", sa.DateTime(timezone=True), nullable=True))
    op.create_foreign_key(
        "fk_users_preferred_country_id_countries",
        "users",
        "countries",
        ["preferred_country_id"],
        ["id"],
        ondelete="SET NULL",
    )
    op.create_index("ix_users_preferred_country_id", "users", ["preferred_country_id"], unique=False)

    op.create_table(
        "password_recovery_tokens",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("token_hash", sa.String(length=64), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("used_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_password_recovery_tokens_user_id", "password_recovery_tokens", ["user_id"], unique=False)
    op.create_index("ix_password_recovery_tokens_token_hash", "password_recovery_tokens", ["token_hash"], unique=True)

    op.create_table(
        "permissions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("key", sa.String(length=100), nullable=False),
        sa.Column("description", sa.String(length=250), nullable=False),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_permissions_key", "permissions", ["key"], unique=True)

    op.create_table(
        "role_permissions",
        sa.Column("role_name", user_role, nullable=False),
        sa.Column("permission_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.ForeignKeyConstraint(["permission_id"], ["permissions.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("role_name", "permission_id"),
    )

    permissions = [
        ("catalog.read", "Consulter le catalogue complet"),
        ("catalog.manage", "Créer et modifier pays, chaînes, catégories et sources"),
        ("users.read", "Consulter les comptes utilisateurs"),
        ("users.manage", "Modifier les comptes et les rôles utilisateurs"),
        ("plans.manage", "Créer et modifier les forfaits"),
        ("payments.read", "Consulter les transactions de paiement"),
        ("payments.refund", "Traiter les remboursements"),
        ("notifications.manage", "Créer et gérer les notifications"),
        ("audit.read", "Consulter le journal administratif"),
        ("settings.manage", "Modifier les paramètres globaux"),
    ]
    permission_rows = [{"id": uuid4(), "key": key, "description": description} for key, description in permissions]
    op.bulk_insert(
        sa.table(
            "permissions",
            sa.column("id", postgresql.UUID(as_uuid=True)),
            sa.column("key", sa.String),
            sa.column("description", sa.String),
        ),
        permission_rows,
    )
    admin_permissions = {"catalog.read", "catalog.manage", "users.read", "plans.manage", "payments.read", "notifications.manage"}
    role_permission_rows = []
    for permission in permission_rows:
        role_permission_rows.append({"role_name": "SUPERADMIN", "permission_id": permission["id"]})
        if permission["key"] in admin_permissions:
            role_permission_rows.append({"role_name": "ADMIN", "permission_id": permission["id"]})
    op.bulk_insert(
        sa.table(
            "role_permissions",
            sa.column("role_name", user_role),
            sa.column("permission_id", postgresql.UUID(as_uuid=True)),
        ),
        role_permission_rows,
    )

    op.create_table(
        "platform_settings",
        sa.Column("key", sa.String(length=120), nullable=False),
        sa.Column("value", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("updated_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["updated_by"], ["users.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("key"),
    )
    op.bulk_insert(
        sa.table(
            "platform_settings",
            sa.column("key", sa.String),
            sa.column("value", postgresql.JSONB),
        ),
        [{"key": "playback.trial_duration_seconds", "value": {"value": 300}}],
    )

    op.create_table(
        "video_sources",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("channel_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("name", sa.String(length=120), nullable=False),
        sa.Column("protocol", sa.String(length=8), nullable=False),
        sa.Column("url_ciphertext", sa.LargeBinary(), nullable=False),
        sa.Column("is_primary", sa.Boolean(), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("priority", sa.Integer(), nullable=False),
        sa.Column("last_checked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("last_status", sa.String(length=24), nullable=True),
        sa.Column("last_error", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.CheckConstraint("protocol IN ('hls', 'dash')", name="ck_video_sources_protocol"),
        sa.ForeignKeyConstraint(["channel_id"], ["channels.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_video_sources_channel_id", "video_sources", ["channel_id"], unique=False)
    op.create_index(
        "uq_video_sources_primary_channel",
        "video_sources",
        ["channel_id"],
        unique=True,
        postgresql_where=sa.text("is_primary IS TRUE"),
    )

    op.create_table(
        "video_qualities",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("source_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("code", sa.String(length=32), nullable=False),
        sa.Column("label", sa.String(length=80), nullable=False),
        sa.Column("height", sa.Integer(), nullable=False),
        sa.Column("bitrate_kbps", sa.Integer(), nullable=False),
        sa.Column("is_available", sa.Boolean(), nullable=False),
        sa.CheckConstraint("height > 0", name="ck_video_qualities_height_positive"),
        sa.CheckConstraint("bitrate_kbps > 0", name="ck_video_qualities_bitrate_positive"),
        sa.ForeignKeyConstraint(["source_id"], ["video_sources.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("source_id", "code", name="uq_video_qualities_source_code"),
    )
    op.create_index("ix_video_qualities_source_id", "video_qualities", ["source_id"], unique=False)

    op.create_table(
        "broadcast_rights",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("channel_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("territory_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("rights_holder", sa.String(length=200), nullable=False),
        sa.Column("contract_reference", sa.String(length=160), nullable=False),
        sa.Column("valid_from", sa.DateTime(timezone=True), nullable=False),
        sa.Column("valid_until", sa.DateTime(timezone=True), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.CheckConstraint("valid_until IS NULL OR valid_until > valid_from", name="ck_broadcast_rights_validity"),
        sa.ForeignKeyConstraint(["channel_id"], ["channels.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["territory_id"], ["countries.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("channel_id", "territory_id", "contract_reference", name="uq_broadcast_rights_contract"),
    )
    op.create_index("ix_broadcast_rights_channel_id", "broadcast_rights", ["channel_id"], unique=False)
    op.create_index("ix_broadcast_rights_territory_id", "broadcast_rights", ["territory_id"], unique=False)

    op.create_table(
        "favorites",
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("channel_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["channel_id"], ["channels.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("user_id", "channel_id"),
    )
    op.create_index("ix_favorites_channel_id", "favorites", ["channel_id"], unique=False)

    op.create_table(
        "watch_history",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("channel_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("watch_session_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("duration_seconds", sa.Integer(), nullable=False),
        sa.Column("data_bytes", sa.BigInteger(), nullable=True),
        sa.Column("quality_code", sa.String(length=32), nullable=True),
        sa.CheckConstraint("duration_seconds >= 0", name="ck_watch_history_duration_nonnegative"),
        sa.CheckConstraint("data_bytes IS NULL OR data_bytes >= 0", name="ck_watch_history_bytes_nonnegative"),
        sa.ForeignKeyConstraint(["channel_id"], ["channels.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["watch_session_id"], ["watch_sessions.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("watch_session_id"),
    )
    op.create_index("ix_watch_history_user_id", "watch_history", ["user_id"], unique=False)
    op.create_index("ix_watch_history_channel_id", "watch_history", ["channel_id"], unique=False)
    op.create_index("ix_watch_history_user_started", "watch_history", ["user_id", "started_at"], unique=False)

    op.create_table(
        "device_registrations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("platform", sa.String(length=16), nullable=False),
        sa.Column("push_token", sa.String(length=512), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.CheckConstraint("platform IN ('android', 'ios', 'web')", name="ck_device_registrations_platform"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_device_registrations_user_id", "device_registrations", ["user_id"], unique=False)
    op.create_index("ix_device_registrations_push_token", "device_registrations", ["push_token"], unique=True)

    op.create_table(
        "notifications",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("kind", sa.String(length=48), nullable=False),
        sa.Column("title", sa.String(length=160), nullable=False),
        sa.Column("body", sa.String(length=1000), nullable=False),
        sa.Column("payload", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("sent_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("read_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_notifications_user_id", "notifications", ["user_id"], unique=False)
    op.create_index("ix_notifications_user_created", "notifications", ["user_id", "created_at"], unique=False)

    op.create_table(
        "notification_preferences",
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("payment_updates", sa.Boolean(), nullable=False),
        sa.Column("subscription_updates", sa.Boolean(), nullable=False),
        sa.Column("new_channels", sa.Boolean(), nullable=False),
        sa.Column("platform_news", sa.Boolean(), nullable=False),
        sa.Column("push_enabled", sa.Boolean(), nullable=False),
        sa.Column("email_enabled", sa.Boolean(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("user_id"),
    )

    op.create_table(
        "admin_audit_logs",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("admin_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("action", sa.String(length=80), nullable=False),
        sa.Column("entity_type", sa.String(length=80), nullable=False),
        sa.Column("entity_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("before_data", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column("after_data", postgresql.JSONB(astext_type=sa.Text()), nullable=True),
        sa.Column("ip_address", sa.String(length=45), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["admin_user_id"], ["users.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_admin_audit_logs_admin_user_id", "admin_audit_logs", ["admin_user_id"], unique=False)
    op.create_index("ix_admin_audit_logs_created_at", "admin_audit_logs", ["created_at"], unique=False)

    op.create_table(
        "payment_methods",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("country_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("provider_code", sa.String(length=48), nullable=False),
        sa.Column("display_name", sa.String(length=100), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("sort_order", sa.Integer(), nullable=False),
        sa.Column("public_configuration", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["country_id"], ["countries.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("country_id", "provider_code", name="uq_payment_methods_country_provider"),
    )
    op.create_index("ix_payment_methods_country_id", "payment_methods", ["country_id"], unique=False)

    op.create_table(
        "payment_transactions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("subscription_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("payment_method_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("provider_code", sa.String(length=48), nullable=False),
        sa.Column("provider_reference", sa.String(length=180), nullable=True),
        sa.Column("idempotency_key", sa.String(length=128), nullable=False),
        sa.Column("status", payment_status, nullable=False),
        sa.Column("amount", sa.Integer(), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("failure_code", sa.String(length=100), nullable=True),
        sa.Column("provider_metadata", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("confirmed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.CheckConstraint("amount >= 0", name="ck_payment_transactions_amount_nonnegative"),
        sa.ForeignKeyConstraint(["payment_method_id"], ["payment_methods.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["subscription_id"], ["subscriptions.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("provider_code", "provider_reference", name="uq_payment_transactions_provider_reference"),
        sa.UniqueConstraint("user_id", "idempotency_key", name="uq_payment_transactions_user_idempotency"),
    )
    op.create_index("ix_payment_transactions_user_id", "payment_transactions", ["user_id"], unique=False)
    op.create_index("ix_payment_transactions_subscription_id", "payment_transactions", ["subscription_id"], unique=False)
    op.create_index("ix_payment_transactions_user_created", "payment_transactions", ["user_id", "created_at"], unique=False)

    op.create_table(
        "payment_webhook_events",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("provider_code", sa.String(length=48), nullable=False),
        sa.Column("event_id", sa.String(length=180), nullable=False),
        sa.Column("transaction_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("payload_sha256", sa.String(length=64), nullable=False),
        sa.Column("received_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("processed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("processing_error", sa.String(length=500), nullable=True),
        sa.ForeignKeyConstraint(["transaction_id"], ["payment_transactions.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("provider_code", "event_id", name="uq_payment_webhook_provider_event"),
    )
    op.create_index("ix_payment_webhook_events_transaction_id", "payment_webhook_events", ["transaction_id"], unique=False)


def downgrade() -> None:
    op.drop_index("ix_payment_webhook_events_transaction_id", table_name="payment_webhook_events")
    op.drop_table("payment_webhook_events")
    op.drop_index("ix_payment_transactions_user_created", table_name="payment_transactions")
    op.drop_index("ix_payment_transactions_subscription_id", table_name="payment_transactions")
    op.drop_index("ix_payment_transactions_user_id", table_name="payment_transactions")
    op.drop_table("payment_transactions")
    op.drop_index("ix_payment_methods_country_id", table_name="payment_methods")
    op.drop_table("payment_methods")
    op.drop_index("ix_admin_audit_logs_created_at", table_name="admin_audit_logs")
    op.drop_index("ix_admin_audit_logs_admin_user_id", table_name="admin_audit_logs")
    op.drop_table("admin_audit_logs")
    op.drop_index("ix_notifications_user_created", table_name="notifications")
    op.drop_index("ix_notifications_user_id", table_name="notifications")
    op.drop_table("notifications")
    op.drop_table("notification_preferences")
    op.drop_index("ix_device_registrations_push_token", table_name="device_registrations")
    op.drop_index("ix_device_registrations_user_id", table_name="device_registrations")
    op.drop_table("device_registrations")
    op.drop_index("ix_watch_history_user_started", table_name="watch_history")
    op.drop_index("ix_watch_history_channel_id", table_name="watch_history")
    op.drop_index("ix_watch_history_user_id", table_name="watch_history")
    op.drop_table("watch_history")
    op.drop_index("ix_favorites_channel_id", table_name="favorites")
    op.drop_table("favorites")
    op.drop_index("ix_broadcast_rights_territory_id", table_name="broadcast_rights")
    op.drop_index("ix_broadcast_rights_channel_id", table_name="broadcast_rights")
    op.drop_table("broadcast_rights")
    op.drop_index("ix_video_qualities_source_id", table_name="video_qualities")
    op.drop_table("video_qualities")
    op.drop_index("uq_video_sources_primary_channel", table_name="video_sources")
    op.drop_index("ix_video_sources_channel_id", table_name="video_sources")
    op.drop_table("video_sources")
    op.drop_table("platform_settings")
    op.drop_table("role_permissions")
    op.drop_index("ix_permissions_key", table_name="permissions")
    op.drop_table("permissions")
    postgresql.ENUM(name="payment_status").drop(op.get_bind(), checkfirst=True)
    op.drop_index("ix_password_recovery_tokens_token_hash", table_name="password_recovery_tokens")
    op.drop_index("ix_password_recovery_tokens_user_id", table_name="password_recovery_tokens")
    op.drop_table("password_recovery_tokens")
    op.drop_index("ix_users_preferred_country_id", table_name="users")
    op.drop_constraint("fk_users_preferred_country_id_countries", "users", type_="foreignkey")
    op.drop_column("users", "password_changed_at")
    op.drop_column("users", "email_verified_at")
    op.drop_column("users", "preferred_country_id")
    op.drop_column("users", "avatar_url")
    op.drop_column("countries", "sort_order")
    op.drop_column("countries", "languages")
    op.drop_column("countries", "timezone")
    op.drop_column("countries", "currency")
