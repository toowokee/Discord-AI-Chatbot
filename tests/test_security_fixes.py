import pytest
from unittest.mock import AsyncMock, MagicMock

from bot.bot import AssistantBot
from bot.config import Config


@pytest.fixture
def bot() -> AssistantBot:
    cfg = Config(discord_token="fake-token")
    return AssistantBot(cfg)


@pytest.mark.asyncio
async async def test_message_remember_requires_manage_guild(bot: AssistantBot) -> None:
    msg = MagicMock()
    msg.author.bot = False
    msg.author.id = 111
    msg.author.guild_permissions.manage_guild = False
    msg.channel.id = 222
    msg.guild.id = 333
    msg.content = "!remember this fact"
    msg.reply = AsyncMock()

    await bot.on_message(msg)

    msg.reply.assert_awaited_once()
    assert "permission" in msg.reply.await_args.args[0]


@pytest.mark.asyncio
async def test_busy_generation_returns_notice(bot: AssistantBot) -> None:
    bot._active_generations.add(222)
    trigger = MagicMock()
    trigger.reply = AsyncMock()

    await bot._generate_response(trigger, [], 111, 222)

    trigger.reply.assert_awaited_once()
    assert "try again" in trigger.reply.await_args.args[0]
