#!/bin/bash
# ============================================================================
# GEA Portal - AI Agent Outputs Table Migration
# ============================================================================
# Creates ai_agent_outputs table for persisting downloadable files generated
# by AI agents (pdf, docx, xlsx, pptx, image, audio, etc.) per (user, SR).
# Run: ./database/scripts/40-create-ai-agent-outputs-table.sh
# ============================================================================

set -e

echo "=============================================="
echo "  AI Agent Outputs Table Migration"
echo "=============================================="
echo ""

docker exec -i feedback_db psql -U ${DB_USER:-feedback_user} -d ${DB_NAME:-feedback} << 'EOF'

CREATE TABLE IF NOT EXISTS ai_agent_outputs (
    id            BIGSERIAL PRIMARY KEY,
    user_id       VARCHAR(255) NOT NULL,
    user_email    VARCHAR(255),
    sr_number     VARCHAR(50)  NOT NULL,
    agent_id      VARCHAR(100) NOT NULL,
    agent_name    VARCHAR(255),
    output_type   VARCHAR(50)  NOT NULL,
    mime_type     VARCHAR(255) NOT NULL,
    filename      VARCHAR(255) NOT NULL,
    stored_path   TEXT         NOT NULL,
    file_size     BIGINT,
    query_text    TEXT,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_ai_agent_outputs_user_sr
    ON ai_agent_outputs(user_id, sr_number, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_ai_agent_outputs_sr
    ON ai_agent_outputs(sr_number, created_at DESC);

SELECT 'ai_agent_outputs ready' AS status, COUNT(*) AS row_count FROM ai_agent_outputs;

EOF

echo ""
echo "✅ ai_agent_outputs table migration complete!"
