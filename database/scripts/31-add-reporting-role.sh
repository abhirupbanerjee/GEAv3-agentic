#!/bin/bash

# ============================================================================
# GEA PORTAL - ADD REPORTING ROLE MIGRATION
# ============================================================================
# Purpose: Add a read-only 'reporting' role with admin-level view access
# The reporting role can view everything an admin sees but cannot edit anything
# Date: April 2026
# ============================================================================

DB_USER="feedback_user"
DB_NAME="feedback"
DB_CONTAINER="feedback_db"

HAS_ERROR=0

echo ""
echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║   GEA PORTAL - ADD REPORTING ROLE                                ║"
echo "║   Read-only admin-level view access                              ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""

# ============================================================================
# STEP 1: VERIFY CONNECTION
# ============================================================================
echo "▶ Step 1: Verifying database connection..."

if ! docker exec $DB_CONTAINER psql -U $DB_USER -d $DB_NAME -c "SELECT 1" > /dev/null 2>&1; then
    echo "  ✗ Cannot connect to database."
    exit 1
fi

echo "  ✓ Database connection successful"
echo ""

# ============================================================================
# STEP 2: UPDATE CHECK CONSTRAINT ON user_roles TO ALLOW 'reporting'
# ============================================================================
echo "▶ Step 2: Updating role_type check constraint..."

if ! docker exec $DB_CONTAINER psql -U $DB_USER -d $DB_NAME -c "
DO \$\$
BEGIN
    -- Drop old constraint if it exists
    ALTER TABLE user_roles DROP CONSTRAINT IF EXISTS user_roles_role_type_check;

    -- Add updated constraint including 'reporting'
    ALTER TABLE user_roles ADD CONSTRAINT user_roles_role_type_check
        CHECK (role_type IN ('admin', 'staff', 'public', 'reporting'));

    RAISE NOTICE 'role_type constraint updated to include reporting';
END
\$\$;" > /dev/null 2>&1; then
    echo "  ✗ Failed to update role_type constraint"
    HAS_ERROR=1
else
    echo "  ✓ role_type constraint updated"
fi
echo ""

# ============================================================================
# STEP 3: INSERT REPORTING ROLE
# ============================================================================
echo "▶ Step 3: Inserting reporting role..."

if ! docker exec $DB_CONTAINER psql -U $DB_USER -d $DB_NAME -c "
INSERT INTO user_roles (role_code, role_name, role_type, description) VALUES
    ('reporting_viewer', 'Reporting Viewer', 'reporting', 'Read-only admin-level access - can view all data but cannot create, edit, or delete anything')
ON CONFLICT (role_code) DO UPDATE SET
    role_name = EXCLUDED.role_name,
    role_type = EXCLUDED.role_type,
    description = EXCLUDED.description;" > /dev/null 2>&1; then
    echo "  ✗ Failed to insert reporting role"
    HAS_ERROR=1
else
    echo "  ✓ Reporting role inserted"
fi
echo ""

# ============================================================================
# STEP 4: VERIFY
# ============================================================================
echo "▶ Step 4: Verifying roles..."

docker exec $DB_CONTAINER psql -U $DB_USER -d $DB_NAME -c "
SELECT role_id, role_code, role_name, role_type FROM user_roles ORDER BY role_id;"

echo ""

if [ $HAS_ERROR -eq 0 ]; then
    echo "✅ Reporting role migration completed successfully!"
else
    echo "⚠️  Migration completed with some errors. Please check above."
fi
echo ""
