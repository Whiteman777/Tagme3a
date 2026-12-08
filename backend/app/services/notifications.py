"""FCM push delivery with an injectable sender for deterministic tests.

The sender is a hard boundary: the alert service decides *whether* a price drop
happened; this module only transports an already-decided message. When Firebase
credentials are absent, a no-op sender logs the payload instead of contacting a
network service.
"""

from __future__ import annotations

import asyncio
from collections.abc import Sequence
from dataclasses import dataclass, field
from typing import Protocol

from app.core.config import settings
from app.core.logging import logger


@dataclass(frozen=True)
class PushMessage:
    title: str
    body: str
    data: dict[str, str] = field(default_factory=dict)


@dataclass(frozen=True)
class PushResult:
    sent: int = 0
    failed: int = 0
    invalid_tokens: tuple[str, ...] = ()
    skipped: bool = False


class PushSender(Protocol):
    async def send(self, tokens: Sequence[str], message: PushMessage) -> PushResult: ...


class NoopPushSender:
    """Used in development and tests when FCM is not configured."""

    async def send(self, tokens: Sequence[str], message: PushMessage) -> PushResult:
        logger.info(
            "push_skipped_no_credentials",
            tokens=len(tokens),
            title=message.title,
        )
        return PushResult(sent=0, failed=0, skipped=True)


class FirebasePushSender:
    """Sends a multicast notification through the Firebase Admin SDK."""

    async def send(self, tokens: Sequence[str], message: PushMessage) -> PushResult:
        if not tokens:
            return PushResult()
        return await asyncio.to_thread(self._send_sync, list(tokens), message)

    @staticmethod
    def _send_sync(tokens: list[str], message: PushMessage) -> PushResult:
        from firebase_admin import messaging  # type: ignore[import-untyped]

        from app.core.security import get_firebase_app

        app = get_firebase_app()
        multicast = messaging.MulticastMessage(
            tokens=tokens,
            notification=messaging.Notification(title=message.title, body=message.body),
            data=message.data,
        )
        response = messaging.send_each_for_multicast(multicast, app=app)
        invalid: list[str] = []
        for token, result in zip(tokens, response.responses, strict=False):
            if result.success:
                continue
            exception = result.exception
            if exception is not None and exception.__class__.__name__ in {
                "UnregisteredError",
                "SenderIdMismatchError",
            }:
                invalid.append(token)
        return PushResult(
            sent=response.success_count,
            failed=response.failure_count,
            invalid_tokens=tuple(invalid),
        )


def get_push_sender() -> PushSender:
    """Return the real sender only when a service account is configured."""
    if settings.FIREBASE_CREDENTIALS.strip():
        return FirebasePushSender()
    return NoopPushSender()
