import firebase_admin
from firebase_admin import credentials, firestore
from datetime import datetime, timezone
from pathlib import Path
from .config import settings

class FirestoreStore:
    def __init__(self):
        key_path = Path(settings.firebase_service_account)
        if not key_path.exists():
            raise RuntimeError(
                f"Firebase service account file not found: {key_path}. "
                "Place the service account JSON in backend and configure .env."
            )
        if not firebase_admin._apps:
            firebase_admin.initialize_app(credentials.Certificate(str(key_path)))
        self.db = firestore.client()

    def _chat(self, guest_id: str, chat_id: str):
        return self.db.collection("nova_guests").document(guest_id).collection("chats").document(chat_id)

    def create_chat(self, guest_id: str, title: str):
        ref = self.db.collection("nova_guests").document(guest_id).collection("chats").document()
        now = datetime.now(timezone.utc).isoformat()
        ref.set({"title": title, "created_at": now, "updated_at": now})
        return {"id": ref.id, "title": title, "updated_at": now}

    def list_chats(self, guest_id: str):
        docs = self.db.collection("nova_guests").document(guest_id).collection("chats").order_by(
            "updated_at", direction=firestore.Query.DESCENDING
        ).stream()
        return [{"id": d.id, **d.to_dict()} for d in docs]

    def get_chat(self, guest_id: str, chat_id: str):
        snap = self._chat(guest_id, chat_id).get()
        if not snap.exists:
            return None
        data = snap.to_dict()
        msgs = self._chat(guest_id, chat_id).collection("messages").order_by("created_at").stream()
        data["id"] = snap.id
        data["messages"] = [{"id": m.id, **m.to_dict()} for m in msgs]
        return data

    def add_message(self, guest_id: str, chat_id: str, role: str, content: str):
        ref = self._chat(guest_id, chat_id)
        if not ref.get().exists:
            return False
        now = datetime.now(timezone.utc).isoformat()
        ref.collection("messages").add({"role": role, "content": content, "created_at": now})
        ref.update({"updated_at": now})
        return True

    def delete_chat(self, guest_id: str, chat_id: str):
        ref = self._chat(guest_id, chat_id)
        if not ref.get().exists:
            return False
        for doc in ref.collection("messages").stream():
            doc.reference.delete()
        ref.delete()
        return True
