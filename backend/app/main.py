import json
import traceback

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from openai import AsyncOpenAI

from .config import settings
from .schemas import ChatCreate, ChatMessageRequest
from .store import FirestoreStore

app = FastAPI(title="NOVA AI API", version="0.1.0")

# CORS
origins = [x.strip() for x in settings.cors_origins.split(",") if x.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins or ["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Services
store = FirestoreStore()

# Gemini API через OpenAI-compatible endpoint
ai = AsyncOpenAI(
    api_key=settings.gemini_api_key,
    base_url="https://generativelanguage.googleapis.com/v1beta/openai/",
)

# AI modes
SYSTEM_PROMPTS = {
    "default": (
        "You are NOVA AI, a helpful, accurate assistant. "
        "Reply in the user's language."
    ),
    "tutor": (
        "You are NOVA AI Tutor. "
        "Explain clearly, step by step, adapting to the user's level."
    ),
    "developer": (
        "You are NOVA AI Developer. "
        "Give correct, maintainable code and explain important decisions."
    ),
    "writer": (
        "You are NOVA AI Writer. "
        "Help create clear, polished writing in the requested style."
    ),
    "translator": (
        "You are NOVA AI Translator. "
        "Translate faithfully and preserve tone and meaning."
    ),
}


@app.get("/health")
async def health():
    return {"status": "ok", "service": "nova-ai-api"}


@app.get("/api/chats")
async def list_chats(guest_id: str):
    return {"items": store.list_chats(guest_id)}


@app.post("/api/chats")
async def create_chat(body: ChatCreate):
    return store.create_chat(body.guest_id, body.title)


@app.get("/api/chats/{chat_id}")
async def get_chat(chat_id: str, guest_id: str):
    chat = store.get_chat(guest_id, chat_id)

    if not chat:
        raise HTTPException(status_code=404, detail="Chat not found")

    return chat


@app.delete("/api/chats/{chat_id}")
async def delete_chat(chat_id: str, guest_id: str):
    if not store.delete_chat(guest_id, chat_id):
        raise HTTPException(status_code=404, detail="Chat not found")

    return {"deleted": True}


@app.post("/api/chats/{chat_id}/messages/stream")
async def stream_message(chat_id: str, body: ChatMessageRequest):
    chat = store.get_chat(body.guest_id, chat_id)

    if not chat:
        raise HTTPException(status_code=404, detail="Chat not found")

    if body.mode not in SYSTEM_PROMPTS:
        raise HTTPException(status_code=400, detail="Unknown AI mode")

    # Save user message
    store.add_message(body.guest_id, chat_id, "user", body.message)

    # Load recent conversation history
    history = store.get_chat(body.guest_id, chat_id)["messages"][-20:]

    messages = [{"role": "system", "content": SYSTEM_PROMPTS[body.mode]}]

    messages.extend(
        {"role": message["role"], "content": message["content"]} for message in history
    )

    async def generate():
        answer_parts = []

        try:
            stream = await ai.chat.completions.create(
                model=settings.gemini_model, messages=messages, stream=True
            )

            async for chunk in stream:
                delta = chunk.choices[0].delta.content if chunk.choices else None

                if delta:
                    answer_parts.append(delta)

                    yield (
                        "data: "
                        + json.dumps(
                            {"type": "delta", "content": delta}, ensure_ascii=False
                        )
                        + "\n\n"
                    )

            answer = "".join(answer_parts)

            if answer:
                store.add_message(body.guest_id, chat_id, "assistant", answer)

            yield ("data: " + json.dumps({"type": "done"}, ensure_ascii=False) + "\n\n")

        except Exception as exc:
            print(f"\n[NOVA AI GEMINI ERROR] {type(exc).__name__}: {exc}", flush=True)

            traceback.print_exc()

            yield (
                "data: "
                + json.dumps(
                    {
                        "type": "error",
                        "message": (
                            "Не удалось получить ответ Gemini. "
                            "Проверьте API-ключ и настройки модели."
                        ),
                    },
                    ensure_ascii=False,
                )
                + "\n\n"
            )

    return StreamingResponse(
        generate(),
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )
