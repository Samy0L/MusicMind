from datetime import datetime, timezone
from uuid import UUID, uuid4
from sqlalchemy import CheckConstraint, DateTime, ForeignKey, Index, JSON, String, Text, Uuid
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

class Base(DeclarativeBase):
    pass

class Identity:
    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=uuid4)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))

class User(Identity, Base):
    __tablename__ = "users"
    subject: Mapped[str] = mapped_column(String(512), unique=True)
    display_name: Mapped[str] = mapped_column(String(120))

class Project(Identity, Base):
    __tablename__ = "projects"
    __table_args__ = (CheckConstraint("revision >= 1", name="positive_revision"), Index("ix_projects_owner_updated", "owner_id", "updated_at"))
    owner_id: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    title: Mapped[str] = mapped_column(String(120))
    description: Mapped[str] = mapped_column(Text, default="")
    revision: Mapped[int] = mapped_column(default=1)
    musical_metadata: Mapped[dict] = mapped_column(JSON, default=dict)

class UserSettings(Identity, Base):
    __tablename__ = "user_settings"
    __table_args__ = (CheckConstraint("a4_hz >= 400 AND a4_hz <= 480", name="valid_a4"), CheckConstraint("theme IN ('dark','light','system')", name="valid_theme"))
    user_id: Mapped[UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True)
    a4_hz: Mapped[float] = mapped_column(default=440.0)
    theme: Mapped[str] = mapped_column(String(10), default="dark")
    preferences: Mapped[dict] = mapped_column(JSON, default=dict)
