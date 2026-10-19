"""Initial foundation tables (future music tables are not yet implemented)."""
from alembic import op
import sqlalchemy as sa

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None

def identity():
    return [sa.Column("id", sa.Uuid(), primary_key=True), sa.Column("created_at", sa.DateTime(timezone=True), nullable=False), sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False)]

def upgrade():
    op.create_table("users", *identity(), sa.Column("subject", sa.String(512), nullable=False, unique=True), sa.Column("display_name", sa.String(120), nullable=False))
    op.create_table("projects", *identity(), sa.Column("owner_id", sa.Uuid(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False), sa.Column("title", sa.String(120), nullable=False), sa.Column("description", sa.Text(), nullable=False), sa.Column("revision", sa.Integer(), nullable=False), sa.Column("musical_metadata", sa.JSON(), nullable=False), sa.CheckConstraint("revision >= 1", name="positive_revision"))
    op.create_index("ix_projects_owner_id", "projects", ["owner_id"])
    op.create_index("ix_projects_owner_updated", "projects", ["owner_id", "updated_at"])
    op.create_table("user_settings", *identity(), sa.Column("user_id", sa.Uuid(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False, unique=True), sa.Column("a4_hz", sa.Float(), nullable=False), sa.Column("theme", sa.String(10), nullable=False), sa.Column("preferences", sa.JSON(), nullable=False), sa.CheckConstraint("a4_hz >= 400 AND a4_hz <= 480", name="valid_a4"), sa.CheckConstraint("theme IN ('dark','light','system')", name="valid_theme"))

def downgrade():
    op.drop_table("user_settings")
    op.drop_index("ix_projects_owner_updated", table_name="projects")
    op.drop_index("ix_projects_owner_id", table_name="projects")
    op.drop_table("projects")
    op.drop_table("users")
