"""LLM inference via Ollama with optional MCP tool calls."""
import asyncio
import json
import logging
import re
from typing import TYPE_CHECKING, Any

import ollama

from config import LLM_SYSTEM_PROMPT, LLM_TIMEOUT_SEC, OLLAMA_HOST, OLLAMA_MODEL

if TYPE_CHECKING:
    from mcp_pool import MCPPool

log = logging.getLogger(__name__)

_client: ollama.AsyncClient | None = None


def _get_client() -> ollama.AsyncClient:
    global _client
    if _client is None:
        _client = ollama.AsyncClient(host=OLLAMA_HOST)
    return _client


def _strip_think_tags(text: str) -> str:
    """Remove <think>...</think> reasoning blocks before speaking via TTS."""
    return re.sub(r"<think>.*?</think>\s*", "", text, flags=re.DOTALL).strip()


def _parse_arguments(raw_args: Any) -> dict:
    if isinstance(raw_args, dict):
        return raw_args
    if isinstance(raw_args, str):
        try:
            parsed = json.loads(raw_args)
            if isinstance(parsed, dict):
                return parsed
        except json.JSONDecodeError:
            pass
    return {}


def _serialize_tool_calls(tool_calls: Any) -> list[dict]:
    out = []
    for tc in tool_calls or []:
        fn = tc.function
        out.append({
            "type": "function",
            "function": {
                "name": fn.name,
                "arguments": _parse_arguments(fn.arguments),
            },
        })
    return out


async def respond(text: str, pool: "MCPPool") -> str:
    """Send `text` to the LLM, execute any tool calls via `pool`, return reply."""
    client = _get_client()
    tools = pool.tool_schemas() if pool else []

    messages = [
        {"role": "system", "content": LLM_SYSTEM_PROMPT},
        {"role": "user",   "content": text},
    ]

    for _ in range(5):  # max tool-call rounds
        kwargs: dict = {
            "model": OLLAMA_MODEL,
            "messages": messages,
            "stream": False,
        }
        if tools:
            kwargs["tools"] = tools

        try:
            response = await asyncio.wait_for(
                client.chat(**kwargs),
                timeout=LLM_TIMEOUT_SEC,
            )
        except asyncio.TimeoutError:
            log.error("LLM timeout after %ds", LLM_TIMEOUT_SEC)
            return "Sorry, the LLM timed out."

        msg = response.message
        assistant_msg: dict[str, Any] = {
            "role": "assistant",
            "content": msg.content or "",
        }
        if msg.tool_calls:
            assistant_msg["tool_calls"] = _serialize_tool_calls(msg.tool_calls)
        messages.append(assistant_msg)

        if not msg.tool_calls:
            return _strip_think_tags(msg.content or "")

        # Execute tool calls
        for tc in msg.tool_calls:
            fn = tc.function
            args = _parse_arguments(fn.arguments)
            log.info("Tool call: %s(%s)", fn.name, args)
            result = await pool.call(fn.name, args)
            log.debug("Tool result: %r", result[:200])
            messages.append({
                "role": "tool",
                "content": result,
            })

    return "Sorry, too many tool rounds."
