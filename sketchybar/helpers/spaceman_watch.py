import json
import os
import select
import signal
import subprocess
import sys
import time


SPACEMAN = "/Applications/Spaceman.app/Contents/MacOS/spaceman"


def workspace_snapshot(line):
    try:
        workspaces = json.loads(line)["workspaces"]
        if not isinstance(workspaces, list):
            return None
        return ",".join(
            f'{space["id"]}:{space["display"]}:{int(space["visible"])}'
            for space in workspaces
            if space.get("display")
        )
    except (AttributeError, KeyError, TypeError, ValueError):
        return None


def snapshots(config_pid):
    with subprocess.Popen(
        [SPACEMAN, "ctl", "subscribe"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    ) as stream:
        try:
            pending = b""
            while os.getppid() == config_pid:
                if not select.select([stream.stdout], [], [], 0.5)[0]:
                    continue
                chunk = stream.stdout.read1(65536)
                if not chunk:
                    break
                *lines, pending = (pending + chunk).split(b"\n")
                for line in lines:
                    state = workspace_snapshot(line)
                    if state is not None:
                        yield state
        finally:
            stream.terminate()


def publish(state):
    subprocess.run(
        ["sketchybar", "--trigger", "spaceman_workspaces", f"WORKSPACES={state}"],
        check=True,
        timeout=2,
    )


def main():
    # Lua execs this bridge directly. Stop when its config is replaced or the bar exits.
    config_pid = os.getppid()
    previous = ""
    while config_pid != 1 and os.getppid() == config_pid:
        try:
            for state in snapshots(config_pid):
                if state != previous:
                    publish(state)
                    previous = state
        except FileNotFoundError:
            pass

        if os.getppid() != config_pid:
            break
        if previous:
            publish("")
            previous = ""
        time.sleep(1)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    main()
