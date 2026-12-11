from bot.providers import OpenAICompatibleProvider, create_provider


def test_openai_provider_init() -> None:
    provider = OpenAICompatibleProvider(
        "https://example.com/v1/",
        "test-key",
        "test-model",
    )
    assert provider._base_url == "https://example.com/v1"
    assert provider._model == "test-model"


def test_create_provider_uses_ollama_by_default() -> None:
    class Config:
        ollama_base_url = "http://localhost:11434"
        ollama_model = "gemma4"
        ai_provider = "ollama"
        ai_fallback_provider = ""
        openai_base_url = ""
        openai_api_key = ""
        openai_model = ""

    provider = create_provider(Config())
    assert provider._model == "gemma4"
