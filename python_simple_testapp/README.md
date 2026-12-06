# python_simple_testapp

A manual playground for the Python `qriib-meet` SDK, mirroring the Flutter
`v4_simple_testapp`. It shows an interactive terminal menu with one entry per
SDK endpoint, grouped into rooms, meetings, projects, recordings, and analytics.
Every prompt is pre-filled with the same defaults as the Flutter forms.

## Run

```bash
cd python_simple_testapp
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt   # installs ../python in editable mode
cp config.example.py config.py    # fill in test-only credentials
python -m testapp.main
```

Press Enter on a prompt to accept its default. Responses are printed as JSON.
Room actions that return a `final_link` print it so you can open it with the
Flutter `qriib_meet` app, since Python cannot render the meeting UI.

Organization-scoped pages (projects) are only sent when
`ORGANIZATION_API_KEY` is set in `config.py`.

Never commit `config.py`; it is ignored by git.
