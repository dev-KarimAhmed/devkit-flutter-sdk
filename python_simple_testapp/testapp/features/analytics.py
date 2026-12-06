"""Analytics page mirroring `lib/features/analytics/get_analytics_page.dart`."""

from __future__ import annotations

from typing import Any

from qriib_meet import QriibMeetClient

from ..ui.console import Page, heading, required_text, run_endpoint


def get_analytics(client: QriibMeetClient, config: Any) -> None:
    heading("Get analytics")
    run_endpoint(
        lambda: client.analytics.get_analytics(
            room_id=required_text("Room ID", config.ROOM_ID)
        )
    )


PAGES: list[tuple[str, Page]] = [("Get analytics", get_analytics)]
