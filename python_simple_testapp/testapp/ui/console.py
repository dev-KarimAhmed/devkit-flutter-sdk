"""Terminal form helpers mirroring the Flutter tester's EndpointPage."""

from __future__ import annotations

import json
from collections.abc import Callable
from typing import Any

from qriib_meet import (
    QriibApiException,
    QriibMeetClient,
    QriibMeetException,
    QriibRoomMetadata,
)

Page = Callable[[QriibMeetClient, Any], None]

BOLD = "\033[1m"
DIM = "\033[2m"
GREEN = "\033[32m"
RED = "\033[31m"
CYAN = "\033[36m"
RESET = "\033[0m"


def heading(title: str, description: str = "") -> None:
    print(f"\n{BOLD}{CYAN}== {title} =={RESET}")
    if description:
        print(f"{DIM}{description}{RESET}")


def ask(label: str, default: str = "") -> str:
    hint = f" [{default}]" if default else ""
    value = input(f"{label}{hint}: ").strip()
    return value or default


def required_text(label: str, default: str = "") -> str:
    value = ask(label, default)
    if not value:
        raise QriibMeetException(f"{label} is required.")
    return value


def optional_text(label: str, default: str = "") -> str | None:
    value = ask(label, default)
    return value or None


def optional_int(label: str, default: str = "") -> int | None:
    value = optional_text(label, default)
    if value is None:
        return None
    try:
        return int(value)
    except ValueError as error:
        raise QriibMeetException(f"{label} must be a number.") from error


def optional_json(label: str) -> Any:
    value = optional_text(f"{label} (optional JSON)")
    if value is None:
        return None
    try:
        return json.loads(value)
    except ValueError as error:
        raise QriibMeetException(f"{label} must be valid JSON.") from error


def choose(label: str, options: list[str], default: str) -> str:
    print(f"{label}: " + " / ".join(options))
    value = ask("Choice", default).lower()
    if value not in options:
        raise QriibMeetException(f"{label} must be one of: {', '.join(options)}.")
    return value


def room_metadata(title_default: str) -> QriibRoomMetadata:
    return QriibRoomMetadata(
        room_title=required_text("Room title", title_default),
        welcome_message=optional_text("Welcome message", "Welcome to the room"),
        room_duration=optional_int("Room duration (minutes)", "60"),
    )


def run_endpoint(
    action: Callable[[], dict[str, Any]],
    on_success: Callable[[dict[str, Any]], None] | None = None,
) -> None:
    """Runs one API call and prints the response or a safe error message."""
    try:
        response = action()
    except (QriibApiException, QriibMeetException) as error:
        print(f"{RED}Error: {error.message}{RESET}")
        if isinstance(error, QriibApiException) and error.status_code is not None:
            print(f"{DIM}HTTP {error.status_code}{RESET}")
        return
    except KeyboardInterrupt:
        print("\nCancelled.")
        return
    print(f"{GREEN}Request completed.{RESET}")
    print(json.dumps(response, indent=2, ensure_ascii=False))
    if on_success is not None:
        on_success(response)
