from pydantic import BaseModel, Field
from typing import Literal

class ChatCreate(BaseModel):
    guest_id: str = Field(min_length=12, max_length=128)
    title: str = Field(default="Новый чат", max_length=120)

class ChatMessageRequest(BaseModel):
    guest_id: str = Field(min_length=12, max_length=128)
    message: str = Field(min_length=1, max_length=12000)
    mode: Literal["default", "tutor", "developer", "writer", "translator"] = "default"

class ChatSummary(BaseModel):
    id: str
    title: str
    updated_at: str
