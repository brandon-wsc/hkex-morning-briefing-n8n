# AGENTS.md

## Project Overview

Minimal n8n project for **Daily HKEX Announcements Morning Briefing (港股公告每日早報)** using a **Deterministic Fetch + Agentic Selection** architecture.

## File Map

- `docker-compose.yml` — Local n8n (`5678`) + Postgres 16 (`hkex-postgres`) stack (`TZ=Asia/Hong_Kong`, `GENERIC_TIMEZONE=Asia/Hong_Kong`).
- `init-db/01-briefings.sql` — Postgres schema for the `hkex_briefings` daily report archive table (`n8n_chat_histories` is auto-created by Postgres Chat Memory).
- `workflows/tool-read-hkex-pdf.json` — Sub-workflow tool (`read_hkex_pdf`) that downloads an HKEX PDF, extracts text, and truncates to 12,000 characters.
- `workflows/hkex-morning-briefing.json` — Main workflow with 08:30 HKT Schedule Trigger, Manual Trigger, and streaming Chat Trigger (`loadPreviousSession: memory`), calling HKEXnews `titleSearchServlet.do`, AI Agent (`lmChatOpenAi` + `Postgres Chat Memory` + `read_hkex_pdf` + `read_past_briefings`), and archiving each briefing to Postgres.
- `README.md` — Setup, import order, credential configuration, and usage instructions.

## Hard Boundaries

1. **Never commit secrets or live credentials.** Keep all credential IDs and chat/workflow IDs as placeholders (`REPLACE_WITH_*`) in `workflows/*.json`. Real API keys belong only inside the local n8n Docker volume (`n8n_data`).
2. **Preserve Deterministic Fetch + Agentic Selection.** Do not add hardcoded keyword filters or Map-Reduce chains. Let the AI Agent inspect the single Markdown table and call `read_hkex_pdf` only for the 3–5 selected filings.
3. **Keep HKEX API parameters intact.** `titleSearchServlet.do` requires `category=0`, `searchType=0`, `stockId=-1`, and `documentType=-1` to return equity company announcements instead of only CBBC notices.
4. **Use Luxon `.toFormat()` in JS Code nodes.** In n8n Code nodes, `$now` is a plain Luxon `DateTime` (`$now.toFormat('yyyy-MM-dd')`), not the expression helper `.format()`.
5. **Keep `responsesApiEnabled: false` on `lmChatOpenAi`.** OpenRouter and other OpenAI-compatible gateways require `/v1/chat/completions`, not OpenAI's Responses API.

## Verification

Before committing changes to `workflows/*.json`:
1. Validate JSON syntax and node/connection integrity.
2. Import into local n8n (`docker compose up -d`) and verify `tool-read-hkex-pdf.json` is published and executes against a live HKEX PDF.
3. Confirm `http://localhost:5678/webhook/hkex-morning-briefing-chat/chat` returns HTTP `200`.
