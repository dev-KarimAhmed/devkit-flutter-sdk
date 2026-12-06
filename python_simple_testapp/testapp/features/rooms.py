"""Room pages mirroring `lib/features/rooms/*_page.dart`."""

from __future__ import annotations

from typing import Any

from qriib_meet import (
    QriibInvitationRole,
    QriibMeetClient,
    QriibPastRoomsOrder,
    QriibUserInfo,
    new_client_room_id,
)

from ..ui.console import (
    Page,
    choose,
    heading,
    optional_int,
    optional_text,
    required_text,
    room_metadata,
    run_endpoint,
)
from .meetings import print_meeting_link


def create_quick_video_room(client: QriibMeetClient, config: Any) -> None:
    heading(
        "Create quick video room", "Create a video room, then show its meeting link."
    )
    run_endpoint(
        lambda: client.rooms.create_quick_video_room(
            project_id=required_text("Project ID", config.PROJECT_ID),
            name=optional_text("Name", "Video room"),
            client_room_id=required_text("Client room ID", new_client_room_id()),
            moderator_id=optional_text("Moderator ID", config.MODERATOR_ID),
            max_participants=optional_text("Max participants", "20"),
            empty_timeout=optional_text("Empty timeout", "1000"),
            metadata=room_metadata("Video room"),
        ),
        lambda response: print_meeting_link(client, response),
    )


def create_quick_audio_room(client: QriibMeetClient, config: Any) -> None:
    heading(
        "Create quick audio room", "Create an audio room, then show its meeting link."
    )
    run_endpoint(
        lambda: client.rooms.create_quick_audio_room(
            project_id=required_text("Project ID", config.PROJECT_ID),
            name=optional_text("Name", "Audio room"),
            client_room_id=required_text("Client room ID", new_client_room_id()),
            moderator_id=optional_text("Moderator ID", config.MODERATOR_ID),
            max_participants=optional_text("Max participants", "20"),
            empty_timeout=optional_text("Empty timeout", "1000"),
            metadata=room_metadata("Audio room"),
        ),
        lambda response: print_meeting_link(client, response),
    )


def create_scheduled_video_room(client: QriibMeetClient, config: Any) -> None:
    heading("Create scheduled video room", "Returns a room_id; start it later.")
    run_endpoint(
        lambda: client.rooms.create_scheduled_video_room(
            project_id=required_text("Project ID", config.PROJECT_ID),
            client_room_id=required_text("Client room ID", new_client_room_id()),
            start_at=required_text("Start at (YYYY-MM-DDTHH:MM)", "2026-12-31T06:16"),
            max_participants=optional_text("Max participants", "20"),
            empty_timeout=optional_text("Empty timeout", "1000"),
            metadata=room_metadata("Scheduled video room"),
        )
    )


def create_scheduled_audio_room(client: QriibMeetClient, config: Any) -> None:
    heading("Create scheduled audio room", "Returns a room_id; start it later.")
    run_endpoint(
        lambda: client.rooms.create_scheduled_audio_room(
            project_id=required_text("Project ID", config.PROJECT_ID),
            client_room_id=required_text("Client room ID", new_client_room_id()),
            start_at=required_text("Start at (YYYY-MM-DDTHH:MM)", "2026-12-31T06:16"),
            max_participants=optional_text("Max participants", "20"),
            empty_timeout=optional_text("Empty timeout", "1000"),
            metadata=room_metadata("Scheduled audio room"),
        )
    )


def start_scheduled_room(client: QriibMeetClient, config: Any) -> None:
    heading(
        "Start scheduled room", "Starts a scheduled room and shows its meeting link."
    )
    run_endpoint(
        lambda: client.rooms.start_scheduled_room(
            required_text("Room ID", config.ROOM_ID),
            name=optional_text("Name"),
        ),
        lambda response: print_meeting_link(client, response),
    )


def join_room(client: QriibMeetClient, config: Any) -> None:
    heading("Join room", "Returns the participant-specific meeting link.")

    def action() -> dict[str, Any]:
        room_id = required_text("Room ID", config.ROOM_ID)
        name = required_text("User name", "Test user")
        role = choose("Role", ["host", "moderator", "attendee"], "attendee")
        is_admin = choose("Is admin", ["yes", "no"], "no") == "yes"
        is_hidden = choose("Is hidden", ["yes", "no"], "no") == "yes"
        return client.rooms.join_room(
            room_id=room_id,
            user_info=QriibUserInfo(
                name=name, role=role, is_admin=is_admin, is_hidden=is_hidden
            ),
        )

    run_endpoint(action, lambda response: print_meeting_link(client, response))


def create_invitation_link(client: QriibMeetClient, config: Any) -> None:
    heading("Create invitation link")
    run_endpoint(
        lambda: client.rooms.create_invitation_link(
            room_id=required_text("Room ID", config.ROOM_ID),
            role=QriibInvitationRole(
                choose("Role", ["host", "moderator", "attendee"], "attendee")
            ),
        )
    )


def end_room(client: QriibMeetClient, config: Any) -> None:
    heading("End room")
    run_endpoint(
        lambda: client.rooms.end_room(required_text("Room ID", config.ROOM_ID))
    )


def get_room_status(client: QriibMeetClient, config: Any) -> None:
    heading("Get room status")
    run_endpoint(
        lambda: client.rooms.get_room_status(required_text("Room ID", config.ROOM_ID))
    )


def get_active_room_info(client: QriibMeetClient, config: Any) -> None:
    heading("Get active room info")
    run_endpoint(
        lambda: client.rooms.get_active_room_info(
            required_text("Room ID", config.ROOM_ID)
        )
    )


def get_active_rooms_info(client: QriibMeetClient, config: Any) -> None:
    heading("Get active rooms info")
    run_endpoint(client.rooms.get_active_rooms_info)


def fetch_past_rooms(client: QriibMeetClient, config: Any) -> None:
    heading("Fetch past rooms")

    def action() -> dict[str, Any]:
        project_id = required_text("Project ID", config.PROJECT_ID)
        room_ids_text = optional_text("Room IDs (comma-separated)")
        room_ids = (
            [item.strip() for item in room_ids_text.split(",") if item.strip()]
            if room_ids_text
            else None
        )
        return client.rooms.fetch_past_rooms(
            project_id=project_id,
            room_ids=room_ids,
            from_=optional_int("From", "0"),
            limit=optional_int("Limit", "10"),
            order_by=QriibPastRoomsOrder(choose("Order by", ["asc", "desc"], "desc")),
        )

    run_endpoint(action)


PAGES: list[tuple[str, Page]] = [
    ("Create quick video room", create_quick_video_room),
    ("Create quick audio room", create_quick_audio_room),
    ("Create scheduled video room", create_scheduled_video_room),
    ("Create scheduled audio room", create_scheduled_audio_room),
    ("Start scheduled room", start_scheduled_room),
    ("Join room", join_room),
    ("Create invitation link", create_invitation_link),
    ("End room", end_room),
    ("Get room status", get_room_status),
    ("Get active room info", get_active_room_info),
    ("Get active rooms info", get_active_rooms_info),
    ("Fetch past rooms", fetch_past_rooms),
]
