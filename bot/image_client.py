import asyncio
import logging
import random
import re
from urllib.parse import quote, urlencode

import aiohttp

logger = logging.getLogger(__name__)

DEFAULT_FREE_BASE_URL = "https://image.pollinations.ai/prompt"
DEFAULT_AUTH_BASE_URL = "https://gen.pollinations.ai/image"
MAX_IMAGE_BYTES = 10 * 1024 * 1024  # 10 MB Discord-safe limit
MAX_PROMPT_LENGTH = 500

_CONTENT_TYPE_EXTENSIONS = {
    "image/png": "png",
    "image/jpeg": "jpg",
    "image/jpg": "jpg",
    "image/webp": "webp",
    "image/gif": "gif",
}

_REQUEST_PREFIX = (
    r"^(?:(?:hey|yo|bro|ok|okay|plz|pls|please|now|just)\b[\s,]*)*"
    r"(?:(?:can|could|would|will)\s+(?:you|u)\s+(?:please\s+|plz\s+|pls\s+)?)?"
)

_IMAGE_REQUEST_PATTERNS = [
    re.compile(
        _REQUEST_PREFIX
        + r"(?:generate|gen|create|make|render|produce|show|give|send)\s+"
        + r"(?:me\s+)?(?:(?:an?|the|some)\s+)?"
        + r"(?:image|img|picture|pic|photo|artwork|art|drawing|illustration|sketch|portrait|wallpaper)"
        + r"\s*(?:of|showing|depicting|with|:)\s*(.+)$",
        re.IGNORECASE | re.DOTALL,
    ),
    re.compile(
        _REQUEST_PREFIX
        + r"(?:draw|paint|sketch|illustrate)\s+"
        + r"(?:me\s+)?(?:(?:an?|the)\s+(?:image|img|picture|pic|photo|drawing|painting|sketch|illustration)\s+of\s+)?"
        + r"(?!(?:conclusions?|attention|up|back|near|closer|comparisons?|parallels?|inspiration|the\s+line|a\s+blank)\b)"
        + r"(.+)$",
        re.IGNORECASE | re.DOTALL,
    ),
]


def extract_image_prompt(text: str) -> str | None:
    """Return the cleaned image prompt if text is a natural image-generation request."""
    if not text:
        return None
    stripped = text.strip()
    for pattern in _IMAGE_REQUEST_PATTERNS:
        match = pattern.match(stripped)
        if not match:
            continue
        prompt = match.group(1).strip()
        # Strip trailing polite suffixes like "please" / "plz" / "pls" and sentence question marks.
        prompt = re.sub(r"[\s,]+(?:please|plz|pls)\s*[.?!]*$", "", prompt, flags=re.IGNORECASE).strip()
        prompt = prompt.rstrip("?").strip()
        if not prompt:
            return None
        if len(prompt) > MAX_PROMPT_LENGTH:
            prompt = prompt[:MAX_PROMPT_LENGTH].rstrip()
        return prompt
    return None


class ImageGenerationError(Exception):
    def __init__(self, message: str, *, rate_limited: bool = False) -> None:
        super().__init__(message)
        self.rate_limited = rate_limited


class PollinationsImageClient:
    def __init__(
        self,
        *,
        api_key: str = "",
        base_url: str = "",
        model: str = "flux",
        width: int = 1024,
        height: int = 1024,
    ) -> None:
        self._api_key = api_key.strip()
        if base_url.strip():
            self._base_url = base_url.strip().rstrip("/")
        elif self._api_key:
            self._base_url = DEFAULT_AUTH_BASE_URL
        else:
            self._base_url = DEFAULT_FREE_BASE_URL
        self._model = model.strip() or "flux"
        self._width = max(256, min(1536, width))
        self._height = max(256, min(1536, height))
        self._session: aiohttp.ClientSession | None = None

    async def _ensure_session(self) -> aiohttp.ClientSession:
        if self._session is None or self._session.closed:
            headers = {"User-Agent": "Discord-AI-Chatbot/1.0"}
            if self._api_key:
                headers["Authorization"] = f"Bearer {self._api_key}"
            self._session = aiohttp.ClientSession(headers=headers)
        return self._session

    async def close(self) -> None:
        if self._session and not self._session.closed:
            await self._session.close()
        self._session = None

    def build_url(self, prompt: str, seed: int | None = None) -> str:
        encoded_prompt = quote(prompt, safe="")
        params = {
            "width": self._width,
            "height": self._height,
            "model": self._model,
            "nologo": "true",
            "seed": seed if seed is not None else random.randint(1, 2**31 - 1),
        }
        return f"{self._base_url}/{encoded_prompt}?{urlencode(params)}"

    async def generate(self, prompt: str) -> tuple[bytes, str]:
        """Generate an image and return (image_bytes, file_extension)."""
        last_error: ImageGenerationError | None = None
        for attempt in range(2):
            try:
                return await self._generate_once(prompt)
            except ImageGenerationError as err:
                last_error = err
                if err.rate_limited or attempt == 1:
                    raise
                logger.warning("Image generation attempt %d failed: %s", attempt + 1, err)
                await asyncio.sleep(2)
        raise last_error or ImageGenerationError("Image generation failed")

    async def _generate_once(self, prompt: str) -> tuple[bytes, str]:
        session = await self._ensure_session()
        url = self.build_url(prompt)
        try:
            async with session.get(
                url,
                timeout=aiohttp.ClientTimeout(total=90, connect=15),
            ) as resp:
                if resp.status in (402, 429):
                    body = await resp.text()
                    raise ImageGenerationError(
                        f"Pollinations rate limit (HTTP {resp.status}): {body[:200]}",
                        rate_limited=True,
                    )
                if resp.status != 200:
                    body = await resp.text()
                    raise ImageGenerationError(
                        f"Pollinations returned HTTP {resp.status}: {body[:200]}"
                    )

                content_type = resp.headers.get("Content-Type", "").split(";", 1)[0].strip().lower()
                if not content_type.startswith("image/"):
                    body = await resp.text()
                    raise ImageGenerationError(
                        f"Expected image response, got '{content_type}': {body[:200]}"
                    )

                chunks: list[bytes] = []
                total = 0
                async for chunk in resp.content.iter_chunked(65536):
                    total += len(chunk)
                    if total > MAX_IMAGE_BYTES:
                        raise ImageGenerationError("Generated image exceeded 10 MB limit")
                    chunks.append(chunk)

                data = b"".join(chunks)
                if not data:
                    raise ImageGenerationError("Image service returned an empty response")

                ext = _CONTENT_TYPE_EXTENSIONS.get(content_type, "jpg")
                return data, ext
        except ImageGenerationError:
            raise
        except aiohttp.ClientError as err:
            raise ImageGenerationError(f"Connection error: {err}") from err
        except TimeoutError as err:
            raise ImageGenerationError("Image generation timed out") from err
        except Exception as err:
            raise ImageGenerationError(f"Unexpected error: {err}") from err
