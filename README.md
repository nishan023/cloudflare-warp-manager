# Cloudflare WARP Manager

Windows menu for the official Cloudflare WARP app. Start it when you need it, connect or disconnect the tunnel, and fully stop it so the service and checked WARP processes are not left running.

This is an unofficial helper. It does not replace the Cloudflare WARP installer, and it is not affiliated with Cloudflare.

## Requirements

- Windows with the official Cloudflare WARP app installed
- `Cloudflare WARP.exe` and `warp-cli.exe` in a standard Program Files location
- The `CloudflareWARP` Windows service
- An administrator prompt (service control needs it)

## Run

1. Right-click `Cloudflare_WARP_Manager.bat`.
2. Choose **Run as administrator**.
3. Leave with **Q**. That runs a full stop, then exits. Closing the window with **X** skips that shutdown.

Opening the manager starts the service on demand and opens the WARP app. It does not force a connection.

## Menu

| Key | Action |
| --- | --- |
| `1` | Start the service and open the WARP app |
| `2` | Connect WARP |
| `3` | Disconnect the tunnel and keep WARP running |
| `4` | Full stop and release checked WARP process memory |
| `R` | Refresh status |
| `Q` | Full stop, then exit |

The dashboard shows the service state, startup type, tunnel status from `warp-cli`, and a memory panel for the WARP app, service, CLI, and diagnostic processes. Memory is shown in MB with a share bar and a total labeled light, moderate, or heavy.

If box borders look wrong in your console, run with ASCII borders:

```bat
set WARP_ASCII=1
Cloudflare_WARP_Manager.bat
```

## Full stop

A full stop does four things, then checks the result:

1. Disconnect the tunnel when the service is running.
2. Set the `CloudflareWARP` service startup type to **Disabled**.
3. Close the WARP app and stop the service.
4. Confirm the service is stopped, startup is disabled, and the checked WARP processes are gone.

Starting again sets the service back to **Manual (on demand)** and starts it. WARP does not stay set to start with Windows.

If the service does not stop, the manager reports that and does not force-kill the WARP service process.

## Repository

| | |
| --- | --- |
| Name | `cloudflare-warp-manager` |
| Description | Windows menu to start, connect, disconnect, and fully stop Cloudflare WARP so it does not stay in memory. |

## Releases

Tags use [semantic versions](https://semver.org/).

| Tag | Meaning |
| --- | --- |
| `v1.0.0` | First release. |
| `v1.0.x` | Later fixes that do not change the menu. |
| `v1.1.0` | Current script. Dashboard, memory panel, and ASCII fallback. |
| `v1.x.0` | New options or status details, with the same shutdown behavior. |
| `v2.0.0` | A change that breaks the current menu, keys, or full-stop checks. |

### v1.1.0

Dashboard release. Same menu keys and full-stop checks as `v1.0.0`.

- Boxed status, memory, and controls panels
- Service, startup type, tunnel, and stop-result rows
- Per-process memory in MB with a share bar and a total
- `WARP_ASCII=1` for plain `+ - |` borders if line drawing looks wrong
- Builds the ESC character at runtime so colors work when the file is saved as UTF-8

### v1.0.0

Initial release of the on-demand Windows manager.

- Administrator check before any service change
- Finds WARP under Program Files, including 32-bit and 64-bit paths
- Start, connect, disconnect, refresh, and quit
- Full stop disconnects, disables service startup, closes the app, stops the service, and verifies the checked processes are gone
- Does not force-kill `warp-svc` when a normal stop fails
