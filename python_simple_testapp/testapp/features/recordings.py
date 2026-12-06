"""Recording pages mirroring `lib/features/recordings/*_page.dart`."""

from __future__ import annotations

from typing import Any

from qriib_meet import QriibMeetClient

from ..ui.console import Page, heading, required_text, run_endpoint


def get_record(client: QriibMeetClient, config: Any) -> None:
    heading("Get record")
    run_endpoint(
        lambda: client.recordings.get_record(
            room_id=required_text("Room ID", config.ROOM_ID)
        )
    )


def get_recording_link(client: QriibMeetClient, config: Any) -> None:
    heading("Get recording link")
    run_endpoint(
        lambda: client.recordings.get_recording_link(
            recording_id=required_text("Recording ID", config.RECORDING_ID)
        )
    )


def get_records(client: QriibMeetClient, config: Any) -> None:
    heading("Get records")
    run_endpoint(
        lambda: client.recordings.get_records(
            project_id=required_text("Project ID", config.PROJECT_ID)
        )
    )


PAGES: list[tuple[str, Page]] = [
    ("Get record", get_record),
    ("Get recording link", get_recording_link),
    ("Get records", get_records),
]
