"""Meeting helpers: the Python tester prints the link instead of opening a UI."""

from __future__ import annotations

from typing import Any

from qriib_meet import QriibMeetClient, QriibMeetException

from ..ui.console import BOLD, DIM, RESET, Page, heading, required_text, run_endpoint


def print_meeting_link(client: QriibMeetClient, response: dict[str, Any]) -> None:
    """Mirrors `openMeetingFromResponse`: validates and shows the final link."""
    try:
        final_link = client.meetings.link_from_response(response)
    except QriibMeetException as error:
        print(f"{DIM}{error.message}{RESET}")
        return
    print(f"\n{BOLD}Meeting link (open it with the Flutter qriib_meet app):{RESET}")
    print(final_link)


def open_video_meeting(client: QriibMeetClient, config: Any) -> None:
    heading(
        "Open video meeting",
        "Paste a final_link to validate it, like the Flutter page.",
    )
    run_endpoint(
        lambda: {
            "final_link": client.meetings.validate_final_link(
                required_text("Final link")
            )
        }
    )


PAGES: list[tuple[str, Page]] = [("Validate a pasted final_link", open_video_meeting)]
