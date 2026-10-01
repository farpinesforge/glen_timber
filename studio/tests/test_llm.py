"""Transient model errors should retry, then park — not dump a traceback."""

from __future__ import annotations

from types import SimpleNamespace

import pytest

from studio import config, llm


def test_connection_reset_is_transient():
    assert llm._is_transient(ConnectionResetError(54, "Connection reset by peer"))
    assert llm._is_transient(RuntimeError("litellm.InternalServerError: errno 54"))
    assert not llm._is_transient(ValueError("model not found"))


def test_complete_retries_then_succeeds(monkeypatch):
    monkeypatch.setattr(config, "OFFLINE", False)
    calls = {"n": 0}

    def flaky(model, messages, tools, reasoning_effort=None):
        calls["n"] += 1
        if calls["n"] < 3:
            raise ConnectionResetError(54, "Connection reset by peer")
        return SimpleNamespace(
            choices=[SimpleNamespace(message=SimpleNamespace(content="ok", tool_calls=None))],
            usage=None,
        )

    monkeypatch.setattr(llm, "_invoke_model", flaky)
    response = llm.complete("gpt-5.6-luna", [{"role": "user", "content": "hi"}], sleep=lambda _s: None)
    assert response.text == "ok"
    assert calls["n"] == 3


def test_complete_gives_up_with_a_readable_error(monkeypatch):
    monkeypatch.setattr(config, "OFFLINE", False)

    def always_down(model, messages, tools, reasoning_effort=None):
        raise ConnectionResetError(54, "Connection reset by peer")

    monkeypatch.setattr(llm, "_invoke_model", always_down)
    with pytest.raises(llm.LLMError, match="after 3 tries"):
        llm.complete("gpt-5.6-luna", [{"role": "user", "content": "hi"}], sleep=lambda _s: None)


def test_pipeline_parks_a_dropped_call_so_you_can_rerun(store):
    from studio.workflows import Studio

    def boom(model, messages, tools):
        raise llm.LLMError("dropped")

    llm.set_fake_handler(boom)
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "House door",
        "Open the house.",
        ["door exists", "tests pass"],
        files_to_touch=["game/scripts/village.gd"],
        out_of_scope="Do not restyle the carpenter.",
    )
    outcome = studio.run_task(task["id"])
    assert outcome.status == "needs_revision"
    assert store.get_task(task["id"])["status"] == "needs_revision"
