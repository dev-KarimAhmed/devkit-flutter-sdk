"""Qriib Python SDK tester: an interactive menu over every SDK endpoint."""

from __future__ import annotations

import logging
import sys
from typing import Any

from qriib_meet import (
    QriibMeetClient,
    QriibOrganizationCredentials,
    QriibProjectCredentials,
)

from .config_loader import load_config
from .features import analytics, meetings, projects, recordings, rooms
from .ui.console import BOLD, DIM, RESET, Page, ask

SECTIONS: list[tuple[str, list[tuple[str, Page]]]] = [
    ("Rooms", rooms.PAGES),
    ("Meetings", meetings.PAGES),
    ("Projects", projects.PAGES),
    ("Recordings", recordings.PAGES),
    ("Analytics", analytics.PAGES),
]


def build_client(config: Any) -> QriibMeetClient:
    organization = None
    if config.ORGANIZATION_API_KEY != "YOUR_ORGANIZATION_API_KEY":
        organization = QriibOrganizationCredentials(
            api_key=config.ORGANIZATION_API_KEY,
            secret_key=config.ORGANIZATION_SECRET_KEY,
        )
    return QriibMeetClient.with_credentials(
        organization=organization,
        project=QriibProjectCredentials(
            api_key=config.PROJECT_API_KEY,
            secret_key=config.PROJECT_SECRET_KEY,
        ),
        base_url=config.BASE_URL,
        enable_network_logging=config.ENABLE_NETWORK_LOGGING,
    )


def print_menu(pages: list[tuple[str, Page]]) -> None:
    print(f"\n{BOLD}Qriib SDK tester{RESET}")
    index = 0
    for title, section_pages in SECTIONS:
        print(f"\n{DIM}{title}{RESET}")
        for label, _ in section_pages:
            index += 1
            print(f"  {index:>2}. {label}")
    print("\n   q. Quit")
    assert index == len(pages)


def main() -> int:
    config = load_config()
    if config.ENABLE_NETWORK_LOGGING:
        logging.basicConfig(level=logging.INFO, format="%(message)s")
    pages = [page for _, section_pages in SECTIONS for page in section_pages]
    with build_client(config) as client:
        while True:
            print_menu(pages)
            try:
                choice = ask("Select").lower()
            except (EOFError, KeyboardInterrupt):
                print()
                return 0
            if choice in ("q", "quit", "exit"):
                return 0
            if not choice.isdigit() or not 1 <= int(choice) <= len(pages):
                print("Enter a number from the menu.")
                continue
            _, page = pages[int(choice) - 1]
            try:
                page(client, config)
            except (EOFError, KeyboardInterrupt):
                print("\nCancelled.")


if __name__ == "__main__":
    sys.exit(main())
