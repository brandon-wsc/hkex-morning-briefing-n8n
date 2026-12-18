# Daily HKEX Announcements Morning Briefing (港股公告每日早報)

A minimal, production-style n8n project for Hong Kong financial media editorial teams. It uses a **Deterministic Fetch + Agentic Selection** architecture with persistent Postgres session memory and a daily briefing archive:

1. **Deterministic Fetch**: Pulls the latest 50 SEHK announcements from HKEXnews (`titleSearchServlet.do`) and formats them into a single clean Markdown table.
2. **Agentic Selection & Verification**: A single AI Agent (`lmChatOpenAi` connected to **OpenRouter**, `maxIterations: 8`, streaming enabled) reviews all titles in one pass, selects the 3–5 most newsworthy items for retail investors, and calls the `read_hkex_pdf` sub-workflow tool **only** on those selected PDFs to verify exact figures.
3. **Persistent Chat Session & Daily Archive (Postgres)**:
   - **Session Memory (`Postgres Chat Memory`)**: Shared between `Chat Trigger` (`loadPreviousSession: memory`) and `AI Agent` using `n8n_chat_histories`, so follow-up questions keep context and refreshing the Chat UI restores the conversation.
   - **Daily Report Archive (`hkex_briefings`)**: Every generated briefing (from 08:30 schedule, manual run, or chat) is archived in Postgres, and the Agent can query past reports via `Tool: read_past_briefings`.
4. **Viewing & Delivery**: Renders the concise Hong Kong Traditional Chinese (書面語) briefing with clickable PDF links directly inside n8n's built-in **Chat UI**. Outputs `今日無重大異動` when no material filings exist.

## Project Structure

```text
.
├── docker-compose.yml                  # Local n8n (5678) + Postgres 16 (Asia/Hong_Kong)
├── init-db/
│   └── 01-briefings.sql                # Creates hkex_briefings archive table on first boot
├── workflows/
│   ├── tool-read-hkex-pdf.json         # Sub-workflow tool: download, extract & truncate PDF
│   └── hkex-morning-briefing.json      # Main workflow: triggers -> fetch -> agent + memory -> save
└── README.md
```

## Quick Start

### 1. Start n8n + Postgres with Docker

```bash
docker compose up -d
```

Open `http://localhost:5678` in your browser and complete the initial local owner setup. Both `TZ` and `GENERIC_TIMEZONE` are set to `Asia/Hong_Kong` so the `08:30` daily schedule runs in HKT.

Postgres starts automatically as `hkex-postgres` (Docker hostname `postgres`, port `5432`, database `hkex_briefing`, user `n8n`, default local password `n8n_local_dev`, customizable via `.env`).

### 2. Import Workflows (Order Matters)

Import the sub-workflow **first** so the main workflow can reference its ID:

1. In n8n, create a new workflow -> click the **⋮** menu -> **Import from File** -> select `workflows/tool-read-hkex-pdf.json` -> click **Save**, then **Publish / Activate** it (n8n v2 requires sub-workflows to be published before the Agent Tool can call them).
2. Create a second workflow -> **Import from File** -> select `workflows/hkex-morning-briefing.json`.
3. Open the **Tool: read_hkex_pdf** node in the main workflow, click **Workflow**, and select **Tool: Read HKEX PDF (read_hkex_pdf)** from the list (or paste its workflow ID).

### 3. Configure Credentials

1. **OpenRouter (via OpenAI API)**:
   - Open the **OpenRouter Chat Model (OpenAI API)** node.
   - Create a new **OpenAI** credential:
     - **API Key**: your OpenRouter API key (`sk-or-v1-...`).
     - **Base URL**: `https://openrouter.ai/api/v1`.
   - Select any available OpenRouter model slug in the node.
   - `Use Responses API` (`responsesApiEnabled`) is pre-set to `false` so tool calling uses OpenRouter's standard `/v1/chat/completions` endpoint.
2. **Postgres (Session Memory + Daily Archive)**:
   - Create a new **Postgres** credential:
     - **Host**: `postgres`
     - **Database**: `hkex_briefing`
     - **User**: `n8n`
     - **Password**: `n8n_local_dev` (or your `POSTGRES_PASSWORD` from `.env`)
     - **Port**: `5432`
     - **SSL**: `Disable` (local Docker network)
   - Assign this credential to **Postgres Chat Memory**, **Tool: read_past_briefings**, and **Save Briefing to Postgres**.

### 4. Usage

1. **Routine 08:30 HKT daily run**: Publish / activate the workflow so the schedule runs automatically every morning and saves each report to `hkex_briefings`.
2. **Built-in Chat UI (streaming + follow-ups + history)**: Open `http://localhost:5678/webhook/hkex-morning-briefing-chat/chat`:
   - Send `今日早報` to generate a streaming briefing.
   - Ask follow-up questions in the same chat (e.g., `再深入解釋第 2 隻股的公告重點`).
   - Ask to check past archived briefings (e.g., `對比昨日早報有甚麼新動向`).
   - Refreshing the browser reloads your session history from Postgres.
3. **Manual editor run**: Click **Execute workflow** anytime to inspect each node's output directly on the canvas.

## Production Resilience

- **Retry On Fail** is enabled on HTTP Request, AI Agent, and Postgres insert nodes.
- **PDF Context Guardrail**: `tool-read-hkex-pdf.json` truncates extracted PDF text to 12,000 characters to prevent token overflow.
- **Iteration Guardrail**: The AI Agent is capped at `maxIterations: 8`.
- **Error Alerting (Optional)**: Create a dedicated error-notification workflow starting with an **Error Trigger** node, then bind it in *Workflow Settings -> Error Workflow*.
