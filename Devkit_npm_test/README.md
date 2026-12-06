# Devkit_npm_test

A standalone Vite browser project that consumes `@vconnct/devkit` exactly as
an external developer would. It lets you enter project credentials in the UI,
runs `client.rooms.fetchPastRooms()`, then shows or copies the structured SDK
response.

## Run with the published package

After `@vconnct/devkit@1.1.0` is published:

```bash
cd /Users/karimahmed/StudioProjects/devkit-flutter-sdk/Devkit_npm_test
npm install
npm run dev
```

Open the local URL printed by Vite, enter the project API key, secret, and
project ID, then select **Fetch past rooms**.

## Run before publication

The following installs the built SDK from the local sibling npm repository:

```bash
npm run install:local
npm run dev
```

## Security note

Credentials are kept only in the current browser tab and are never stored in
source, local storage, or committed files. Use this project only locally; do
not deploy it or expose credentials through a public browser application.
