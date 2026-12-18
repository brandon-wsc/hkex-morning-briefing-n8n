# Daily HKEX Announcements Morning Briefing (港股公告每日早報)

A minimal, production-style n8n project for Hong Kong financial media editorial teams. It uses a **Deterministic Fetch + Agentic Selection** architecture:

1. **Deterministic Fetch**: Pulls the latest 50 SEHK announcements from HKEXnews (`titleSearchServlet.do`) and formats them into a single clean Markdown table.
2. **Agentic Selection & Verification**: A single AI Agent (`lmChatOpenAi` connected to **OpenRouter**, default `google/gemini-2.5-flash`, `maxIterations: 8`) reviews all titles in one pass, selects the 3–5 most newsworthy items for retail investors, and calls the `read_hkex_pdf` sub-workflow tool **only** on those selected PDFs to verify exact figures.
3. **Viewing & Delivery**: Renders the concise Hong Kong Traditional Chinese (書面語) briefing directly inside n8n's built-in **Chat UI** (`When chat message received` / hosted chat page), and stores every 08:30 scheduled run in **Executions**. Outputs `今日無重大異動` when no material filings exist. You can also append Telegram, Slack, or Notion nodes anytime.

## Project Structure

```text
.
├── docker-compose.yml                  # Local n8n on port 5678 (Asia/Hong_Kong)
├── workflows/
│   ├── tool-read-hkex-pdf.json         # Sub-workflow tool: download, extract & truncate PDF
│   └── hkex-morning-briefing.json      # Main workflow: schedule/manual -> fetch -> agent -> deliver
└── README.md
```

## Quick Start

### 1. Start n8n with Docker

```bash
docker compose up -d
```

Open `http://localhost:5678` in your browser and complete the initial local owner setup. Both `TZ` and `GENERIC_TIMEZONE` are set to `Asia/Hong_Kong` so the `08:30` daily schedule runs in HKT.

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
   - Model defaults to `google/gemini-2.5-flash` (you can change it to any OpenRouter model slug, e.g. `anthropic/claude-3.5-sonnet` or `openai/gpt-4o-mini`).
   - `Use Responses API` (`responsesApiEnabled`) is pre-set to `false` so tool calling uses OpenRouter's standard `/v1/chat/completions` endpoint.
2. **Optional Delivery Node**:
   - By default, no external messaging app is required: the briefing renders directly in n8n's built-in **Chat UI** and is recorded in **Executions**.
   - If you later want push notifications, attach a **Telegram**, **Slack**, **Email**, or **Notion** node after **AI Agent (Editorial Selection)** using `={{ $json.output }}`.

### 4. Scheduled (08:30 HKT) + Built-in Chat UI + Manual Triggers

**Schedule Trigger (08:30 HKT)**, **Manual Trigger**, and **When chat message received (Chat Trigger)** are all wired into **Fetch HKEX Announcements**:

1. **Routine 08:30 HKT daily run**: Publish / activate the workflow so the schedule runs automatically every morning. Review past runs in **Executions** -> **AI Agent (Editorial Selection)** -> `output`.
2. **Built-in Chat UI (anytime)**: Click **Open chat** in the workflow editor, or open `http://localhost:5678/webhook/hkex-morning-briefing-chat/chat` in your browser and send any message (e.g., `今日早報`) to get a formatted Markdown briefing immediately.
3. **Manual editor run**: Click **Execute workflow** (or the play icon on **Manual Trigger**) anytime to inspect each node's output directly on the canvas.

## Production Resilience

- **Retry On Fail** is enabled on HTTP Request, AI Agent, and Telegram nodes.
- **PDF Context Guardrail**: `tool-read-hkex-pdf.json` truncates extracted PDF text to 12,000 characters to prevent token overflow.
- **Iteration Guardrail**: The AI Agent is capped at `maxIterations: 8`.
- **Error Alerting (Optional)**: Create a dedicated error-notification workflow starting with an **Error Trigger** node, then bind it in *Workflow Settings -> Error Workflow*.
