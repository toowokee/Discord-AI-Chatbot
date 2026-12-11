import asyncio
import json
import logging
from typing import Any, Protocol

import aiohttp

from bot.ollama_client import OllamaClient, OllamaError

logger = logging.getLogger(__name__)


class AIProvider(Protocol):
    async def chat(self, messages: list[dict[str, str]], **options: Any) -> str: ...
    async def check_health(self) -> bool: ...
    async def preload_model(self) -> bool: ...
    async def close(self) -> None: ...


class OpenAICompatibleProvider:
    def __init__(self, base_url: str, api_key: str, model: str) -> None:
        self._base_url = base_url.rstrip("/")
        self._api_key = api_key
        self._model = model
        self._session: aiohttp.ClientSession | None = None

    async def _ensure_session(self) -> aiohttp.ClientSession:
        if self._session is None or self._session.closed:
            headers = {"Content-Type": "application/json"}
            if self._api_key:
                headers["Authorization"] = f"Bearer {self._api_key}"
            self._session = aiohttp.ClientSession(
                base_url=self._base_url,
                headers=headers,
            )
        return self._session

    async def chat(self, messages: list[dict[str, str]], **options: Any) -> str:
        session = await self._ensure_session()
        payload = {
            "model": self._model,
            "messages": messages,
            "temperature": options.get("temperature"),
            "top_p": options.get("top_p"),
            "max_tokens": options.get("num_predict"),
        }
        payload = {key: value for key, value in payload.items() if value is not None}

        for attempt in range(3):
            try:
                async with session.post(
                    "/chat/completions",
                    json=payload,
                    timeout=aiohttp.ClientTimeout(total=180, connect=15),
                ) as response:
                    body = await response.text()
                    if response.status not in (200, 201):
                        raise OllamaError(
                            f"OpenAI-compatible provider returned HTTP {response.status}: {body[:200]}"
                        )
                    try:
                        data = json.loads(body)
                    except json.JSONDecodeError as err:
                        raise OllamaError("OpenAI-compatible provider returned invalid JSON") from err
                    choices = data.get("choices") or []
                    if not choices:
                        raise OllamaError("OpenAI-compatible provider returned no choices")
                    return choices[0].get("message", {}).get("content", "")
            except OllamaError:
                if attempt == 2:
                    raise
            except (aiohttp.ClientError, TimeoutError) as err:
                if attempt == 2:
                    raise OllamaError(f"Connection error: {err}") from err
            await asyncio.sleep(2 ** attempt)

        raise OllamaError("OpenAI-compatible provider request failed")

    async def check_health(self) -> bool:
        session = await self._ensure_session()
        try:
            async with session.get(
                "/models",
                timeout=aiohttp.ClientTimeout(total=10),
            ) as response:
                return response.status == 200
        except Exception:
            return False

    async def preload_model(self) -> bool:
        return await self.check_health()

    async def close(self) -> None:
        if self._session and not self._session.closed:
            await self._session.close()
        self._session = None


class FallbackProvider:
    def __init__(self, primary: AIProvider, fallback: AIProvider) -> None:
        self.primary = primary
        self.fallback = fallback

    async def chat(self, messages: list[dict[str, str]], **options: Any) -> str:
        try:
            return await self.primary.chat(messages, **options)
        except Exception as err:
            logger.warning("Primary AI provider failed; using fallback: %s", err)
            return await self.fallback.chat(messages, **options)

    async def check_health(self) -> bool:
        return await self.primary.check_health() or await self.fallback.check_health()

    async def preload_model(self) -> bool:
        return await self.primary.preload_model()

    async def close(self) -> None:
        await self.primary.close()
        await self.fallback.close()


def create_provider(config: Any) -> AIProvider:
    ollama = OllamaClient(
        base_url=config.ollama_base_url,
        model=config.ollama_model,
    )

    def build(name: str) -> AIProvider:
        if name == "openai":
            return OpenAICompatibleProvider(
                base_url=config.openai_base_url,
                api_key=config.openai_api_key,
                model=config.openai_model,
            )
        return ollama

    primary = build(config.ai_provider)
    fallback_name = config.ai_fallback_provider
    if fallback_name and fallback_name != config.ai_provider:
        return FallbackProvider(primary, build(fallback_name))
    return primary
