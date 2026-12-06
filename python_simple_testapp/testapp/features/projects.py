"""Project pages mirroring `lib/features/projects/*_page.dart`."""

from __future__ import annotations

from typing import Any

from qriib_meet import QriibMeetClient, QriibProjectStatus

from ..ui.console import (
    Page,
    choose,
    heading,
    optional_json,
    optional_text,
    required_text,
    run_endpoint,
)


def create_project(client: QriibMeetClient, config: Any) -> None:
    heading("Create project", "Requires organization credentials.")
    run_endpoint(
        lambda: client.projects.create_project(
            organization_id=required_text("Organization ID", config.ORGANIZATION_ID),
            project_name=required_text("Project name", "Test project"),
        )
    )


def get_project(client: QriibMeetClient, config: Any) -> None:
    heading("Get project")
    run_endpoint(
        lambda: client.projects.get_project(
            project_id=required_text("Project ID", config.PROJECT_ID)
        )
    )


def get_projects(client: QriibMeetClient, config: Any) -> None:
    heading("Get projects")
    run_endpoint(
        lambda: client.projects.get_projects(
            organization_id=required_text("Organization ID", config.ORGANIZATION_ID)
        )
    )


def update_project(client: QriibMeetClient, config: Any) -> None:
    heading(
        "Update project", "Leave a field empty to skip it. At least one is required."
    )

    def action() -> dict[str, Any]:
        project_id = required_text("Project ID", config.PROJECT_ID)
        default_choice = choose(
            "Default project", ["unchanged", "true", "false"], "unchanged"
        )
        default_project = (
            None if default_choice == "unchanged" else default_choice == "true"
        )
        return client.projects.update_project(
            project_id=project_id,
            default_project=default_project,
            webhook_url=optional_text("Webhook URL"),
            logout_url=optional_text("Logout URL"),
            room_features=optional_json("Room features"),
            default_lock_settings=optional_json("Default lock settings"),
        )

    run_endpoint(action)


def update_project_status(client: QriibMeetClient, config: Any) -> None:
    heading("Update project status")
    run_endpoint(
        lambda: client.projects.update_project_status(
            project_id=required_text("Project ID", config.PROJECT_ID),
            status=QriibProjectStatus(
                choose("Status", ["active", "inactive"], "active")
            ),
        )
    )


PAGES: list[tuple[str, Page]] = [
    ("Create project", create_project),
    ("Get project", get_project),
    ("Get projects", get_projects),
    ("Update project", update_project),
    ("Update project status", update_project_status),
]
