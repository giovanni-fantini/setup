#!/bin/bash
ORG=${ORGANISATION:-easol}
. "$HOME/.${ORG}.sh" 2>/dev/null
exec npx -y @modelcontextprotocol/server-postgres "$POSTGRES_MCP_URL"
