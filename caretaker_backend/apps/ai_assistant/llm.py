# ==========================================================
# Optional LLM backend for the in-app assistant.
#
# Off by default: the assistant answers from knowledge.py and needs
# no paid key. To let Claude write the answers set in .env:
#
#   AI_ASSISTANT_PROVIDER=anthropic
#   ANTHROPIC_API_KEY=sk-ant-...
#   AI_ASSISTANT_MODEL=claude-opus-5-5        (optional)
#
# and install the SDK once:  pip install anthropic
# Any error (no key, network, refusal) falls back to the built-in
# answer, so the chat always replies.
# ==========================================================
import logging

from django.conf import settings

from . import knowledge

logger = logging.getLogger(__name__)

_client = None


def enabled():
    return (getattr(settings, "AI_ASSISTANT_PROVIDER", "") or "").lower() == "anthropic"


def _get_client():
    global _client
    if _client is None:
        import anthropic  # optional dependency
        key = getattr(settings, "ANTHROPIC_API_KEY", "") or None
        _client = anthropic.Anthropic(api_key=key, timeout=30.0, max_retries=1)
    return _client


def _system_prompt(role, user_name):
    group = knowledge.role_group(role)
    who = {"CUSTOMER": "a customer (family of a patient)",
           "CARETAKER": "a caretaker (care worker)",
           "ADMIN": "an administrator"}[group]
    return (
        "You are the help assistant inside the Caretaker mobile app, a home-care service "
        "that books caretakers for patients, rents / sells medical instruments and handles "
        f"payments and complaints. You are talking to {who}"
        + (f" named {user_name}" if user_name else "") + ".\n"
        "Answer only questions about using this app, using the help topics below. Give "
        "short numbered steps with the exact button and screen names from the topics. "
        "Reply in the language the user writes in (English, Marathi or Hindi; Marathi or "
        "Hindi typed in English letters is common - answer the same way). If the topics "
        "do not cover the question, say so briefly and suggest raising a complaint or "
        "contacting the admin. Never give medical advice or diagnoses; for health "
        "emergencies tell them to call 108 or their doctor. Do not invent features, "
        "prices or phone numbers.\n\n# Help topics\n\n" + knowledge.knowledge_text(role)
    )


def reply(message, role, history=(), user_name=""):
    """Returns the LLM's text, or None to use the built-in answer."""
    if not enabled():
        return None
    try:
        client = _get_client()
        messages = [
            {"role": "user" if h["sender"] == "USER" else "assistant", "content": h["message"]}
            for h in history if h.get("message")
        ]
        # The API needs user/assistant turns to alternate, starting with user.
        cleaned = []
        for m in messages:
            if cleaned and cleaned[-1]["role"] == m["role"]:
                cleaned[-1]["content"] += "\n" + m["content"]
            elif cleaned or m["role"] == "user":
                cleaned.append(m)
        if cleaned and cleaned[-1]["role"] == "user":
            cleaned[-1]["content"] += "\n" + message
        else:
            cleaned.append({"role": "user", "content": message})
        cleaned = cleaned[-12:]
        while cleaned[0]["role"] != "user":
            cleaned = cleaned[1:]

        response = client.beta.messages.create(
            model=getattr(settings, "AI_ASSISTANT_MODEL", "") or "claude-opus-5-5",
            max_tokens=2000,
            system=_system_prompt(role, user_name),
            messages=cleaned,
            output_config={"effort": "low"},
            betas=["server-side-fallback-2026-07-01"],
            fallbacks="default",
        )
        if response.stop_reason == "refusal":
            return None
        text = "".join(b.text for b in response.content if b.type == "text").strip()
        return text or None
    except Exception:
        logger.exception("AI assistant LLM call failed; using built-in answer")
        return None
