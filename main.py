import logging
import json
import sys

from bot.bot import AssistantBot
from bot.config import Config


class JsonLogFormatter(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        payload = {
            "timestamp": self.formatTime(record, "%Y-%m-%dT%H:%M:%S"),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
        }
        if record.exc_info:
            payload["exception"] = self.formatException(record.exc_info)
        return json.dumps(payload)


def setup_logging(level: str, json_format: bool = False) -> None:
    log_level = getattr(logging, level.upper(), logging.WARNING)
    if json_format:
        handler = logging.StreamHandler(sys.stdout)
        handler.setFormatter(JsonLogFormatter())
        logging.basicConfig(
            level=log_level,
            handlers=[handler],
        )
    else:
        logging.basicConfig(
            level=log_level,
            format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
            datefmt="%H:%M:%S",
            stream=sys.stdout,
        )
    logging.getLogger("discord").setLevel(logging.WARNING)
    logging.getLogger("discord.http").setLevel(logging.ERROR)
    logging.getLogger("aiohttp").setLevel(logging.WARNING)


def main() -> None:
    config = Config()
    try:
        config.validate()
    except ValueError as err:
        print(f"Config error: {err}", file=sys.stderr, flush=True)
        sys.exit(1)

    setup_logging(config.log_level, config.log_format == "json")
    print(f"Connecting to Discord (model: {config.ollama_model})...", flush=True)

    bot = AssistantBot(config)
    bot.run(config.discord_token, log_handler=None)


if __name__ == "__main__":
    main()
